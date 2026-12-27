package com.shengyu.module.platform.service.datasource;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants;
import com.shengyu.framework.tenant.core.datasource.*;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceBindReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceInitReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceInitRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceMigrateBackRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourcePurgeRespVO;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceDO;
import com.shengyu.module.platform.dal.mysql.datasource.TenantDataSourceBindingMapper;
import com.shengyu.module.platform.dal.mysql.datasource.TenantDataSourceMapper;
import com.shengyu.module.system.api.im.ImSyncResetApi;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.sql.*;
import java.util.*;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0;

/**
 * 租户独立库纯净表结构初始化与存量数据迁移校验引擎（大厂控制面/数据面严格分离标准）：
 * 1. 严格排除所有平台控制面与全局基础设施表（platform_* / tenant* / infra_* / qrtz_* / system_saas_user / system_oauth2_* / plug_* / im_meme），
 *    绝不将平台敏感表或全局元表复制到租户独立库；
 * 2. 仅提取纯租户业务数据面表（含 tenant_id 且非控制面表）的 DDL，在目标空库中幂等建表（CREATE TABLE IF NOT EXISTS）；
 * 3. 可选按 WHERE tenant_id = #{tenantId} 批量幂等同步该租户存量业务数据（绝不混入其他租户行）；
 * 4. 迁移完成后自动执行源库与目标库逐表行数一致性比对校验，输出结构化报告。
 *
 * @author 圣钰科技
 */
@Service
@MasterDS
@RequiredArgsConstructor
@Slf4j
public class TenantDataSourceProvisionService {

    /**
     * 平台控制面表清单（即使含 tenant_id 也永留 master，绝不初始化到租户独立库）
     */
    private static final Set<String> CONTROL_PLANE_EXACT_TABLES = Set.of(
            "tenant",
            "system_saas_user",
            "system_oauth2_access_token",
            "system_oauth2_refresh_token",
            "system_oauth2_approve",
            "system_oauth2_code",
            "system_tenant_invite",
            "system_tenant_join_apply",
            "plug_order",
            "plug_order_item",
            "plug_tenant",
            "im_meme"
    );

    private static final Set<String> CONTROL_PLANE_PREFIXES = Set.of(
            "platform_",
            "tenant_",
            "infra_",
            "qrtz_"
    );

    private final TenantDataSourceMapper dataSourceMapper;
    private final TenantDataSourceBindingMapper bindingMapper;
    private final TenantDataSourceService tenantDataSourceService;
    private final TenantDataSourceCrypto crypto;
    private final DataSource masterDataSource;
    private final ObjectProvider<TenantSshTunnelManager> sshTunnelManagerProvider;

    @Autowired(required = false)
    private ImSyncResetApi imSyncResetApi;

    public TenantDataSourceInitRespVO initializeTenantDatabase(TenantDataSourceInitReqVO reqVO) {
        long start = System.currentTimeMillis();
        TenantDataSourceDO ds = dataSourceMapper.selectById(reqVO.getDsId());
        if (ds == null) {
            throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "目标数据源不存在");
        }
        if (ds.getTenantId() != null && ds.getTenantId() > 0 && !ds.getTenantId().equals(reqVO.getTenantId())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "目标数据源不属于当前租户，禁止跨租户初始化");
        }
        TenantDbTypeEnum dbType = TenantDbTypeEnum.of(ds.getDbType());
        if (dbType != TenantDbTypeEnum.MYSQL) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "当前一键自动建表引擎仅支持 MySQL 8 目标库（PostgreSQL / DM8 请先导入对应方言业务表 DDL 后再绑定）");
        }

        String targetUrl = resolveTargetJdbcUrl(ds);
        String targetPassword = crypto.decrypt(ds.getPasswordCipher());
        boolean syncData = !Boolean.FALSE.equals(reqVO.getSyncTenantData());

        int tablesCreated = 0;
        int tablesExisted = 0;
        long totalRowsMigrated = 0L;
        List<String> mismatchedTables = new ArrayList<>();

        try (Connection masterConn = masterDataSource.getConnection();
             Connection targetConn = openTargetConnection(ds, targetUrl, targetPassword)) {

            String masterCatalog = masterConn.getCatalog();
            String targetCatalog = targetConn.getCatalog();
            if (StrUtil.equalsIgnoreCase(masterCatalog, targetCatalog)
                    && StrUtil.equalsIgnoreCase(masterConn.getMetaData().getURL(), targetConn.getMetaData().getURL())) {
                throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "目标数据源不能指向平台主库自身");
            }

            List<String> businessTables = discoverPureTenantBusinessTables(masterConn, masterCatalog);
            Set<String> existingTargetTables = listExistingTables(targetConn, targetCatalog);

            try (Statement targetStmt = targetConn.createStatement()) {
                targetStmt.execute("SET FOREIGN_KEY_CHECKS = 0");
            }

            try {
                for (String table : businessTables) {
                    if (existingTargetTables.contains(table.toLowerCase(Locale.ROOT))) {
                        tablesExisted++;
                    } else {
                        String createDdl = fetchCreateTableDdl(masterConn, table);
                        String idempotentDdl = createDdl.replaceFirst("(?i)^CREATE\\s+TABLE\\s+", "CREATE TABLE IF NOT EXISTS ");
                        try (Statement targetStmt = targetConn.createStatement()) {
                            targetStmt.execute(idempotentDdl);
                        }
                        tablesCreated++;
                    }

                    if (syncData) {
                        long sourceCount = countTenantRows(masterConn, table, reqVO.getTenantId());
                        if (sourceCount > 0) {
                            totalRowsMigrated += copyTenantRows(masterConn, targetConn, table, reqVO.getTenantId());
                        }
                        long targetCount = countTenantRows(targetConn, table, reqVO.getTenantId());
                        if (targetCount < sourceCount) {
                            mismatchedTables.add(table + "(源:" + sourceCount + ",目标:" + targetCount + ")");
                        }
                    }
                }
            } finally {
                try (Statement targetStmt = targetConn.createStatement()) {
                    targetStmt.execute("SET FOREIGN_KEY_CHECKS = 1");
                } catch (Exception ignore) {
                }
            }

            long elapsedMs = System.currentTimeMillis() - start;
            boolean verified = mismatchedTables.isEmpty();
            String msg = String.format(
                    "初始化完成：纯业务表 %d 张（新建 %d / 已存在 %d），严格排除平台控制面表；%s，耗时 %dms",
                    businessTables.size(), tablesCreated, tablesExisted,
                    syncData ? ("同步租户数据 " + totalRowsMigrated + " 行，行数校验" + (verified ? "全部一致" : "存在差异")) : "未同步存量数据（全新空表）",
                    elapsedMs
            );
            log.info("[TenantDataSourceProvision] tenantId={}, dsKey={}, {}", reqVO.getTenantId(), ds.getDsKey(), msg);

            // 独立库初始化完成后轮换租户数据纪元，并通过 WebSocket 实时向在线端推送强清缓存指令
            if (imSyncResetApi != null) {
                try {
                    imSyncResetApi.rotateEpochAndBroadcast(reqVO.getTenantId(), "DEDICATED_DB_INIT");
                } catch (Exception e) {
                    log.warn("[TenantDataSourceProvision] 独立库初始化后广播强清指令失败: tenantId={}, error={}",
                            reqVO.getTenantId(), e.getMessage());
                }
            }

            return TenantDataSourceInitRespVO.builder()
                    .dsKey(ds.getDsKey())
                    .tenantId(reqVO.getTenantId())
                    .dbType(ds.getDbType())
                    .totalBusinessTables(businessTables.size())
                    .tablesCreated(tablesCreated)
                    .tablesExisted(tablesExisted)
                    .rowsMigrated(totalRowsMigrated)
                    .verified(verified)
                    .elapsedMs(elapsedMs)
                    .message(msg)
                    .mismatchedTables(mismatchedTables)
                    .build();
        } catch (SQLException ex) {
            log.error("[TenantDataSourceProvision] 初始化租户独立库失败: tenantId={}, dsKey={}", reqVO.getTenantId(), ds.getDsKey(), ex);
            throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(),
                    "初始化租户独立库失败: " + ex.getMessage());
        }
    }

    /**
     * 安全反向回迁：租户独立/分组库 -> 平台共享主库（全自动 4 步闭环）：
     * 1. 自动开启租户迁库只读保护窗口（423 拦截写请求，防止回迁期间数据分叉）；
     * 2. 清理共享主库中该租户的 71 张业务表旧快照，再从独立库全量回灌最新数据；
     * 3. 逐表核对 独立库 vs 共享主库 行数一致性；
     * 4. 校验通过后自动切换路由回 SHARED_POOL（master）并广播全集群，随后关闭只读窗口。
     */
    public TenantDataSourceMigrateBackRespVO migrateBackToSharedPool(Long tenantId) {
        long start = System.currentTimeMillis();
        TenantDataSourceBindingDO binding = bindingMapper.selectByTenantId(tenantId);
        if (binding == null || TenantIsolationModeEnum.SHARED_POOL.getCode().equals(binding.getIsolationMode())
                || "master".equals(binding.getPrimaryDsKey())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "该租户当前已在平台共享主库，无需反向回迁");
        }
        TenantDataSourceDO sourceDs = dataSourceMapper.selectByDsKey(binding.getPrimaryDsKey());
        if (sourceDs == null) {
            throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "当前绑定的主数据源(" + binding.getPrimaryDsKey() + ")不存在");
        }

        // 1. 开启短时只读保护窗口
        tenantDataSourceService.toggleTenantReadOnly(tenantId, true);
        boolean switchedBack = false;
        try {
            String sourceUrl = resolveTargetJdbcUrl(sourceDs);
            String sourcePassword = crypto.decrypt(sourceDs.getPasswordCipher());
            int tablesSynced = 0;
            long rowsDeletedFromShared = 0L;
            long rowsMigratedBack = 0L;
            List<String> mismatchedTables = new ArrayList<>();

            try (Connection masterConn = masterDataSource.getConnection();
                 Connection sourceConn = openTargetConnection(sourceDs, sourceUrl, sourcePassword)) {

                String masterCatalog = masterConn.getCatalog();
                String sourceCatalog = sourceConn.getCatalog();
                List<String> businessTables = discoverPureTenantBusinessTables(masterConn, masterCatalog);
                Set<String> sourceTables = listExistingTables(sourceConn, sourceCatalog);

                try (Statement masterStmt = masterConn.createStatement()) {
                    masterStmt.execute("SET FOREIGN_KEY_CHECKS = 0");
                }
                try {
                    for (String table : businessTables) {
                        if (!sourceTables.contains(table.toLowerCase(Locale.ROOT))) {
                            continue;
                        }
                        long sourceCount = countTenantRows(sourceConn, table, tenantId);
                        rowsDeletedFromShared += deleteTenantRows(masterConn, table, tenantId);
                        if (sourceCount > 0) {
                            rowsMigratedBack += copyTenantRows(sourceConn, masterConn, table, tenantId);
                        }
                        long masterCount = countTenantRows(masterConn, table, tenantId);
                        if (masterCount < sourceCount) {
                            mismatchedTables.add(table + "(独立库:" + sourceCount + ",共享库:" + masterCount + ")");
                        }
                        tablesSynced++;
                    }
                } finally {
                    try (Statement masterStmt = masterConn.createStatement()) {
                        masterStmt.execute("SET FOREIGN_KEY_CHECKS = 1");
                    } catch (Exception ignore) {
                    }
                }

                boolean verified = mismatchedTables.isEmpty();
                if (!verified) {
                    throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(),
                            "反向回迁行数校验未通过，已中止切流并保持原独立库运行，差异表: " + String.join(", ", mismatchedTables));
                }

                // 4. 校验全部一致 -> 原子切换路由回共享主库并关闭只读保护
                TenantDataSourceBindReqVO bindReq = new TenantDataSourceBindReqVO();
                bindReq.setTenantId(tenantId);
                bindReq.setIsolationMode(TenantIsolationModeEnum.SHARED_POOL.getCode());
                bindReq.setPrimaryDsKey("master");
                bindReq.setReadonlyDsKeys("");
                bindReq.setRwSplitEnabled(false);
                bindReq.setLoadBalanceStrategy(TenantLoadBalanceStrategyEnum.ROUND_ROBIN.getCode());
                bindReq.setMasterStickyMs(3000L);
                bindReq.setSkipTenantLine(false);
                bindReq.setReadOnly(false);
                bindReq.setForceDowngrade(true);
                bindReq.setRemark("反向回迁至共享主库完成（原主库: " + sourceDs.getDsKey() + "）");
                tenantDataSourceService.bindTenantDataSource(bindReq);
                switchedBack = true;

                long elapsedMs = System.currentTimeMillis() - start;
                String msg = String.format(
                        "反向回迁完成：同步纯业务表 %d 张，覆盖清理共享库旧行 %d 条、回灌独立库最新行 %d 条，逐表校验全部一致并已切回共享主库，耗时 %dms",
                        tablesSynced, rowsDeletedFromShared, rowsMigratedBack, elapsedMs);
                log.info("[TenantDataSourceProvision] migrateBack tenantId={}, sourceDsKey={}, {}", tenantId, sourceDs.getDsKey(), msg);
                // 反向回迁完成后轮换数据纪元，并实时广播强清指令给在线端
                if (imSyncResetApi != null) {
                    try {
                        imSyncResetApi.rotateEpochAndBroadcast(tenantId, "MIGRATE_BACK_TO_SHARED");
                    } catch (Exception e) {
                        log.warn("[TenantDataSourceProvision] 反向回迁后广播强清指令失败: tenantId={}, error={}",
                                tenantId, e.getMessage());
                    }
                }
                return TenantDataSourceMigrateBackRespVO.builder()
                        .tenantId(tenantId)
                        .sourceDsKey(sourceDs.getDsKey())
                        .totalBusinessTables(businessTables.size())
                        .tablesSynced(tablesSynced)
                        .rowsDeletedFromShared(rowsDeletedFromShared)
                        .rowsMigratedBack(rowsMigratedBack)
                        .verified(true)
                        .elapsedMs(elapsedMs)
                        .message(msg)
                        .mismatchedTables(mismatchedTables)
                        .build();
            } catch (SQLException ex) {
                log.error("[TenantDataSourceProvision] 反向回迁失败: tenantId={}, sourceDsKey={}", tenantId, sourceDs.getDsKey(), ex);
                throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(), "反向回迁失败: " + ex.getMessage());
            }
        } finally {
            // 若中途异常未完成切回，自动恢复原独立库读写状态，避免租户长期卡在只读态
            if (!switchedBack) {
                try {
                    tenantDataSourceService.toggleTenantReadOnly(tenantId, false);
                } catch (Exception ignore) {
                }
            }
        }
    }

    /**
     * 清理共享主库历史残留数据（仅限已稳定运行在独立/分组库的租户）：
     * 1. 硬性校验当前路由绝不能是 SHARED_POOL / master；
     * 2. 仅清理 71 张纯租户业务表中 WHERE tenant_id = ? 的历史行，绝不触碰任何平台控制面表。
     */
    public TenantDataSourcePurgeRespVO purgeSharedPoolResidualData(Long tenantId) {
        long start = System.currentTimeMillis();
        TenantDataSourceBindingDO binding = bindingMapper.selectByTenantId(tenantId);
        if (binding == null || TenantIsolationModeEnum.SHARED_POOL.getCode().equals(binding.getIsolationMode())
                || "master".equals(binding.getPrimaryDsKey())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "安全拦截：该租户当前正在使用平台共享主库，严禁清理共享库数据！");
        }

        int tablesPurged = 0;
        long rowsPurged = 0L;
        try (Connection masterConn = masterDataSource.getConnection()) {
            String masterCatalog = masterConn.getCatalog();
            List<String> businessTables = discoverPureTenantBusinessTables(masterConn, masterCatalog);
            try (Statement masterStmt = masterConn.createStatement()) {
                masterStmt.execute("SET FOREIGN_KEY_CHECKS = 0");
            }
            try {
                for (String table : businessTables) {
                    long deleted = deleteTenantRows(masterConn, table, tenantId);
                    if (deleted > 0) {
                        tablesPurged++;
                        rowsPurged += deleted;
                    }
                }
            } finally {
                try (Statement masterStmt = masterConn.createStatement()) {
                    masterStmt.execute("SET FOREIGN_KEY_CHECKS = 1");
                } catch (Exception ignore) {
                }
            }

            long elapsedMs = System.currentTimeMillis() - start;
            String msg = String.format(
                    "共享库残留清理完成：扫描纯业务表 %d 张，清理 %d 张表共 %d 行历史数据（平台控制面表与独立库 %s 数据均不受影响），耗时 %dms",
                    businessTables.size(), tablesPurged, rowsPurged, binding.getPrimaryDsKey(), elapsedMs);
            log.info("[TenantDataSourceProvision] purgeShared tenantId={}, activeDs={}, {}", tenantId, binding.getPrimaryDsKey(), msg);
            return TenantDataSourcePurgeRespVO.builder()
                    .tenantId(tenantId)
                    .activePrimaryDsKey(binding.getPrimaryDsKey())
                    .tablesScanned(businessTables.size())
                    .tablesPurged(tablesPurged)
                    .rowsPurged(rowsPurged)
                    .elapsedMs(elapsedMs)
                    .message(msg)
                    .build();
        } catch (SQLException ex) {
            log.error("[TenantDataSourceProvision] 清理共享库残留失败: tenantId={}", tenantId, ex);
            throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(), "清理共享库残留失败: " + ex.getMessage());
        }
    }

    private long deleteTenantRows(Connection conn, String table, Long tenantId) throws SQLException {
        String sql = "DELETE FROM `" + table + "` WHERE tenant_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, tenantId);
            return ps.executeUpdate();
        }
    }

    /**
     * 判断表名是否属于纯租户业务数据面表（供单元测试与初始化引擎共用）
     */
    public static boolean isPureTenantBusinessTable(String tableName) {
        if (StrUtil.isBlank(tableName)) {
            return false;
        }
        String lower = tableName.toLowerCase(Locale.ROOT);
        if (CONTROL_PLANE_EXACT_TABLES.contains(lower)) {
            return false;
        }
        for (String prefix : CONTROL_PLANE_PREFIXES) {
            if (lower.startsWith(prefix)) {
                return false;
            }
        }
        return true;
    }

    private List<String> discoverPureTenantBusinessTables(Connection masterConn, String schema) throws SQLException {
        String sql = """
                SELECT DISTINCT t.table_name
                FROM information_schema.tables t
                INNER JOIN information_schema.columns c
                  ON t.table_schema = c.table_schema
                 AND t.table_name = c.table_name
                 AND c.column_name = 'tenant_id'
                WHERE t.table_schema = ?
                  AND t.table_type = 'BASE TABLE'
                ORDER BY t.table_name
                """;
        List<String> tables = new ArrayList<>();
        try (PreparedStatement ps = masterConn.prepareStatement(sql)) {
            ps.setString(1, schema);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String table = rs.getString(1);
                    if (isPureTenantBusinessTable(table)) {
                        tables.add(table);
                    }
                }
            }
        }
        return tables;
    }

    private Set<String> listExistingTables(Connection conn, String schema) throws SQLException {
        Set<String> set = new HashSet<>();
        String sql = "SELECT table_name FROM information_schema.tables WHERE table_schema = ? AND table_type = 'BASE TABLE'";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, schema);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    set.add(rs.getString(1).toLowerCase(Locale.ROOT));
                }
            }
        }
        return set;
    }

    private String fetchCreateTableDdl(Connection masterConn, String table) throws SQLException {
        try (Statement stmt = masterConn.createStatement();
             ResultSet rs = stmt.executeQuery("SHOW CREATE TABLE `" + table + "`")) {
            if (rs.next()) {
                return rs.getString(2);
            }
        }
        throw new SQLException("无法读取表结构 DDL: " + table);
    }

    private long countTenantRows(Connection conn, String table, Long tenantId) throws SQLException {
        String sql = "SELECT COUNT(*) FROM `" + table + "` WHERE tenant_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, tenantId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getLong(1) : 0L;
            }
        }
    }

    private long copyTenantRows(Connection masterConn, Connection targetConn, String table, Long tenantId) throws SQLException {
        String selectSql = "SELECT * FROM `" + table + "` WHERE tenant_id = ?";
        long copied = 0L;
        try (PreparedStatement selectPs = masterConn.prepareStatement(selectSql)) {
            selectPs.setLong(1, tenantId);
            try (ResultSet rs = selectPs.executeQuery()) {
                ResultSetMetaData meta = rs.getMetaData();
                int colCount = meta.getColumnCount();
                StringBuilder cols = new StringBuilder();
                StringBuilder placeholders = new StringBuilder();
                for (int i = 1; i <= colCount; i++) {
                    if (i > 1) {
                        cols.append(", ");
                        placeholders.append(", ");
                    }
                    cols.append('`').append(meta.getColumnName(i)).append('`');
                    placeholders.append('?');
                }
                String insertSql = "INSERT IGNORE INTO `" + table + "` (" + cols + ") VALUES (" + placeholders + ")";
                boolean prevAutoCommit = targetConn.getAutoCommit();
                targetConn.setAutoCommit(false);
                try (PreparedStatement insertPs = targetConn.prepareStatement(insertSql)) {
                    int batch = 0;
                    while (rs.next()) {
                        for (int i = 1; i <= colCount; i++) {
                            insertPs.setObject(i, rs.getObject(i));
                        }
                        insertPs.addBatch();
                        batch++;
                        copied++;
                        if (batch >= 200) {
                            insertPs.executeBatch();
                            batch = 0;
                        }
                    }
                    if (batch > 0) {
                        insertPs.executeBatch();
                    }
                    targetConn.commit();
                } catch (SQLException ex) {
                    targetConn.rollback();
                    throw ex;
                } finally {
                    targetConn.setAutoCommit(prevAutoCommit);
                }
            }
        }
        return copied;
    }

    private Connection openTargetConnection(TenantDataSourceDO ds, String targetUrl, String password) throws SQLException {
        java.util.Properties props = new java.util.Properties();
        if (StrUtil.isNotBlank(ds.getUsername())) {
            props.setProperty("user", ds.getUsername());
        }
        if (password != null) {
            props.setProperty("password", password);
        }
        if (TenantNetworkModeEnum.of(ds.getNetworkMode()) == TenantNetworkModeEnum.SSL
                && StrUtil.isNotBlank(ds.getSslTrustStorePath())) {
            String sslPwd = crypto.decrypt(ds.getSslTrustStorePwdCipher());
            String trustPath = ds.getSslTrustStorePath().trim();
            if (targetUrl != null && targetUrl.startsWith("jdbc:postgresql")) {
                props.setProperty("ssl", "true");
                props.setProperty("sslrootcert", trustPath);
            } else {
                props.setProperty("useSSL", "true");
                props.setProperty("requireSSL", "true");
                props.setProperty("trustCertificateKeyStoreUrl", trustPath.startsWith("file:") ? trustPath : "file:" + trustPath);
                if (StrUtil.isNotBlank(sslPwd)) {
                    props.setProperty("trustCertificateKeyStorePassword", sslPwd);
                }
            }
        }
        return DriverManager.getConnection(targetUrl, props);
    }

    private String resolveTargetJdbcUrl(TenantDataSourceDO ds) {
        if (TenantNetworkModeEnum.of(ds.getNetworkMode()) == TenantNetworkModeEnum.SSH_TUNNEL) {
            TenantSshTunnelManager sshManager = sshTunnelManagerProvider.getIfAvailable();
            if (sshManager != null) {
                TenantDataSourceConfig cfg = TenantDataSourceConfig.builder()
                        .dsKey(ds.getDsKey())
                        .networkMode(TenantNetworkModeEnum.SSH_TUNNEL)
                        .jdbcUrl(ds.getJdbcUrl())
                        .sshHost(ds.getSshHost())
                        .sshPort(ds.getSshPort())
                        .sshUsername(ds.getSshUsername())
                        .sshPassword(crypto.decrypt(ds.getSshPasswordCipher()))
                        .sshPrivateKey(crypto.decrypt(ds.getSshPrivateKeyCipher()))
                        .remoteDbHost(ds.getRemoteDbHost())
                        .remoteDbPort(ds.getRemoteDbPort())
                        .build();
                return sshManager.ensureTunnelAndRewriteUrl(cfg);
            }
        }
        return ds.getJdbcUrl();
    }

}
