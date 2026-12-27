package com.shengyu.module.platform.service.datasource;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants;
import com.shengyu.framework.tenant.core.datasource.*;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceBindReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceSaveReqVO;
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
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0;

/**
 * 平台租户数据源与隔离路由管理 Service 实现（强制走控制面 master 主库）
 *
 * @author 圣钰科技
 */
@Service
@MasterDS
@RequiredArgsConstructor
@Slf4j
public class TenantDataSourceServiceImpl implements TenantDataSourceService {

    private final TenantDataSourceMapper dataSourceMapper;
    private final TenantDataSourceBindingMapper bindingMapper;
    private final TenantDataSourceCrypto crypto;
    private final ObjectProvider<TenantDynamicDataSourceManager> dataSourceManagerProvider;
    private final ObjectProvider<TenantRemoteDataSourceGuard> remoteGuardProvider;
    private final ObjectProvider<TenantDataSourceSyncService> syncServiceProvider;
    private final ObjectProvider<TenantDataSourceRouter> routerProvider;

    @Autowired(required = false)
    private ImSyncResetApi imSyncResetApi;

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long createDataSource(TenantDataSourceSaveReqVO reqVO) {
        validateDsKeyUnique(reqVO.getDsKey(), null);
        TenantDbTypeEnum.of(reqVO.getDbType());
        if (StrUtil.isBlank(reqVO.getPassword())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "新增数据源时密码不能为空");
        }
        TenantDataSourceDO entity = TenantDataSourceDO.builder()
                .tenantId(reqVO.getTenantId() != null ? reqVO.getTenantId() : 0L)
                .dsKey(reqVO.getDsKey().trim())
                .name(reqVO.getName().trim())
                .dbType(TenantDbTypeEnum.of(reqVO.getDbType()).getCode())
                .jdbcUrl(reqVO.getJdbcUrl().trim())
                .username(reqVO.getUsername().trim())
                .passwordCipher(crypto.encrypt(reqVO.getPassword()))
                .networkMode(TenantNetworkModeEnum.of(reqVO.getNetworkMode()).getCode())
                .sshHost(reqVO.getSshHost())
                .sshPort(reqVO.getSshPort())
                .sshUsername(reqVO.getSshUsername())
                .sshPasswordCipher(crypto.encrypt(reqVO.getSshPassword()))
                .sshPrivateKeyCipher(crypto.encrypt(reqVO.getSshPrivateKey()))
                .remoteDbHost(reqVO.getRemoteDbHost())
                .remoteDbPort(reqVO.getRemoteDbPort())
                .sslTrustStorePath(reqVO.getSslTrustStorePath())
                .sslTrustStorePwdCipher(crypto.encrypt(reqVO.getSslTrustStorePassword()))
                .maxPoolSize(reqVO.getMaxPoolSize() != null ? reqVO.getMaxPoolSize() : 10)
                .minIdle(reqVO.getMinIdle() != null ? reqVO.getMinIdle() : 1)
                .connectionTimeoutMs(reqVO.getConnectionTimeoutMs() != null ? reqVO.getConnectionTimeoutMs() : 3000L)
                .socketTimeoutMs(reqVO.getSocketTimeoutMs() != null ? reqVO.getSocketTimeoutMs() : 15000)
                .status(reqVO.getStatus() != null ? reqVO.getStatus() : 0)
                .healthStatus("UNKNOWN")
                .remark(reqVO.getRemark())
                .build();
        dataSourceMapper.insert(entity);
        return entity.getId();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateDataSource(TenantDataSourceSaveReqVO reqVO) {
        if (reqVO.getId() == null) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "数据源编号不能为空");
        }
        TenantDataSourceDO existing = dataSourceMapper.selectById(reqVO.getId());
        if (existing == null) {
            throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "数据源不存在");
        }
        validateDsKeyUnique(reqVO.getDsKey(), reqVO.getId());
        TenantDbTypeEnum.of(reqVO.getDbType());

        existing.setDsKey(reqVO.getDsKey().trim());
        existing.setName(reqVO.getName().trim());
        existing.setDbType(TenantDbTypeEnum.of(reqVO.getDbType()).getCode());
        existing.setJdbcUrl(reqVO.getJdbcUrl().trim());
        existing.setUsername(reqVO.getUsername().trim());
        if (StrUtil.isNotBlank(reqVO.getPassword())) {
            existing.setPasswordCipher(crypto.encrypt(reqVO.getPassword()));
        }
        existing.setNetworkMode(TenantNetworkModeEnum.of(reqVO.getNetworkMode()).getCode());
        existing.setSshHost(reqVO.getSshHost());
        existing.setSshPort(reqVO.getSshPort());
        existing.setSshUsername(reqVO.getSshUsername());
        if (StrUtil.isNotBlank(reqVO.getSshPassword())) {
            existing.setSshPasswordCipher(crypto.encrypt(reqVO.getSshPassword()));
        }
        if (StrUtil.isNotBlank(reqVO.getSshPrivateKey())) {
            existing.setSshPrivateKeyCipher(crypto.encrypt(reqVO.getSshPrivateKey()));
        }
        existing.setRemoteDbHost(reqVO.getRemoteDbHost());
        existing.setRemoteDbPort(reqVO.getRemoteDbPort());
        existing.setSslTrustStorePath(reqVO.getSslTrustStorePath());
        if (StrUtil.isNotBlank(reqVO.getSslTrustStorePassword())) {
            existing.setSslTrustStorePwdCipher(crypto.encrypt(reqVO.getSslTrustStorePassword()));
        }
        if (reqVO.getMaxPoolSize() != null) {
            existing.setMaxPoolSize(reqVO.getMaxPoolSize());
        }
        if (reqVO.getMinIdle() != null) {
            existing.setMinIdle(reqVO.getMinIdle());
        }
        if (reqVO.getConnectionTimeoutMs() != null) {
            existing.setConnectionTimeoutMs(reqVO.getConnectionTimeoutMs());
        }
        if (reqVO.getSocketTimeoutMs() != null) {
            existing.setSocketTimeoutMs(reqVO.getSocketTimeoutMs());
        }
        if (reqVO.getStatus() != null) {
            existing.setStatus(reqVO.getStatus());
        }
        existing.setRemark(reqVO.getRemark());
        dataSourceMapper.updateById(existing);

        // 广播全集群热摘除旧连接池，下次请求按新配置懒加载重建
        evictDataSourcePool(existing.getDsKey());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteDataSource(Long id) {
        TenantDataSourceDO existing = dataSourceMapper.selectById(id);
        if (existing == null) {
            return;
        }
        long boundCount = bindingMapper.selectCountByPrimaryDsKey(existing.getDsKey());
        if (boundCount > 0) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "该数据源仍绑定了 " + boundCount + " 个租户主库，请先解绑或迁移后再删除");
        }
        long readonlyBoundCount = bindingMapper.selectList().stream()
                .filter(b -> b.getReadonlyDsKeys() != null && b.getReadonlyDsKeys().contains(existing.getDsKey()))
                .count();
        if (readonlyBoundCount > 0) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "该数据源仍被 " + readonlyBoundCount + " 个租户作为只读从库绑定，请先解绑后再删除");
        }
        dataSourceMapper.deleteById(id);
        evictDataSourcePool(existing.getDsKey());
    }

    @Override
    public TenantDataSourceRespVO getDataSource(Long id) {
        TenantDataSourceDO ds = dataSourceMapper.selectById(id);
        if (ds == null) {
            return null;
        }
        return toRespVO(ds, getActiveKeys());
    }

    @Override
    public List<TenantDataSourceRespVO> getDataSourceList(Long tenantId, String name, String dbType, Integer status) {
        Set<String> activeKeys = getActiveKeys();
        return dataSourceMapper.selectListByCondition(tenantId, name, dbType, status).stream()
                .map(ds -> toRespVO(ds, activeKeys))
                .toList();
    }

    @Override
    public TenantDataSourceTestResult testDataSourceById(Long id) {
        TenantDataSourceDO ds = dataSourceMapper.selectById(id);
        if (ds == null) {
            throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "数据源不存在");
        }
        TenantDataSourceConfig config = TenantDataSourceConfig.builder()
                .dsKey(ds.getDsKey())
                .dbType(TenantDbTypeEnum.of(ds.getDbType()))
                .jdbcUrl(ds.getJdbcUrl())
                .username(ds.getUsername())
                .password(crypto.decrypt(ds.getPasswordCipher()))
                .connectionTimeoutMs(ds.getConnectionTimeoutMs())
                .socketTimeoutMs(ds.getSocketTimeoutMs())
                .networkMode(TenantNetworkModeEnum.of(ds.getNetworkMode()))
                .sshHost(ds.getSshHost())
                .sshPort(ds.getSshPort())
                .sshUsername(ds.getSshUsername())
                .sshPassword(crypto.decrypt(ds.getSshPasswordCipher()))
                .sshPrivateKey(crypto.decrypt(ds.getSshPrivateKeyCipher()))
                .remoteDbHost(ds.getRemoteDbHost())
                .remoteDbPort(ds.getRemoteDbPort())
                .sslTrustStorePath(ds.getSslTrustStorePath())
                .sslTrustStorePassword(crypto.decrypt(ds.getSslTrustStorePwdCipher()))
                .build();
        TenantDynamicDataSourceManager manager = dataSourceManagerProvider.getIfAvailable();
        if (manager == null) {
            throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(), "动态数据源管理器未就绪");
        }
        TenantDataSourceTestResult result = manager.testConnection(config);
        // 更新健康巡检状态
        TenantDataSourceDO update = new TenantDataSourceDO();
        update.setId(ds.getId());
        update.setHealthStatus(result.isSuccess() ? "HEALTHY" : "UNHEALTHY");
        update.setLastCheckTime(LocalDateTime.now());
        update.setLastCheckMessage(StrUtil.maxLength(result.getMessage(), 480));
        dataSourceMapper.updateById(update);
        return result;
    }

    @Override
    public TenantDataSourceTestResult testDataSourceConfig(TenantDataSourceSaveReqVO reqVO) {
        TenantDataSourceDO existing = reqVO.getId() != null ? dataSourceMapper.selectById(reqVO.getId()) : null;
        String password = StrUtil.isNotBlank(reqVO.getPassword())
                ? reqVO.getPassword()
                : (existing != null ? crypto.decrypt(existing.getPasswordCipher()) : null);
        String sshPassword = StrUtil.isNotBlank(reqVO.getSshPassword())
                ? reqVO.getSshPassword()
                : (existing != null ? crypto.decrypt(existing.getSshPasswordCipher()) : null);
        String sshPrivateKey = StrUtil.isNotBlank(reqVO.getSshPrivateKey())
                ? reqVO.getSshPrivateKey()
                : (existing != null ? crypto.decrypt(existing.getSshPrivateKeyCipher()) : null);
        String sslTrustStorePassword = StrUtil.isNotBlank(reqVO.getSslTrustStorePassword())
                ? reqVO.getSslTrustStorePassword()
                : (existing != null ? crypto.decrypt(existing.getSslTrustStorePwdCipher()) : null);

        TenantDataSourceConfig config = TenantDataSourceConfig.builder()
                .dsKey(StrUtil.blankToDefault(reqVO.getDsKey(), "temp-test"))
                .dbType(TenantDbTypeEnum.of(reqVO.getDbType()))
                .jdbcUrl(reqVO.getJdbcUrl())
                .username(reqVO.getUsername())
                .password(password)
                .connectionTimeoutMs(reqVO.getConnectionTimeoutMs())
                .socketTimeoutMs(reqVO.getSocketTimeoutMs())
                .networkMode(TenantNetworkModeEnum.of(reqVO.getNetworkMode()))
                .sshHost(reqVO.getSshHost())
                .sshPort(reqVO.getSshPort())
                .sshUsername(reqVO.getSshUsername())
                .sshPassword(sshPassword)
                .sshPrivateKey(sshPrivateKey)
                .remoteDbHost(reqVO.getRemoteDbHost())
                .remoteDbPort(reqVO.getRemoteDbPort())
                .sslTrustStorePath(reqVO.getSslTrustStorePath())
                .sslTrustStorePassword(sslTrustStorePassword)
                .build();
        TenantDynamicDataSourceManager manager = dataSourceManagerProvider.getIfAvailable();
        if (manager == null) {
            throw exception0(GlobalErrorCodeConstants.INTERNAL_SERVER_ERROR.getCode(), "动态数据源管理器未就绪");
        }
        return manager.testConnection(config);
    }

    @Override
    public void evictDataSourcePool(String dsKey) {
        TenantDataSourceSyncService syncService = syncServiceProvider.getIfAvailable();
        if (syncService != null) {
            syncService.publishEvictDataSource(dsKey);
            return;
        }
        TenantDynamicDataSourceManager manager = dataSourceManagerProvider.getIfAvailable();
        if (manager != null) {
            manager.evict(dsKey);
        }
        TenantDataSourceRouter router = routerProvider.getIfAvailable();
        if (router != null) {
            router.evictAllRoutes();
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void bindTenantDataSource(TenantDataSourceBindReqVO reqVO) {
        TenantIsolationModeEnum mode = TenantIsolationModeEnum.of(reqVO.getIsolationMode());
        String primaryDsKey = reqVO.getPrimaryDsKey().trim();
        if (!"master".equals(primaryDsKey)) {
            TenantDataSourceDO ds = dataSourceMapper.selectByDsKey(primaryDsKey);
            if (ds == null) {
                throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "目标数据源(" + primaryDsKey + ")不存在");
            }
            if (ds.getTenantId() != null && ds.getTenantId() > 0 && !ds.getTenantId().equals(reqVO.getTenantId())) {
                throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "目标数据源(" + primaryDsKey + ")属于其他租户，禁止跨租户绑定");
            }
        }
        if (StrUtil.isNotBlank(reqVO.getReadonlyDsKeys())) {
            for (String replicaKey : reqVO.getReadonlyDsKeys().split(",")) {
                String trimmed = replicaKey.trim();
                if (trimmed.isEmpty()) {
                    continue;
                }
                TenantDataSourceDO replica = dataSourceMapper.selectByDsKey(trimmed);
                if (replica == null) {
                    throw exception0(GlobalErrorCodeConstants.NOT_FOUND.getCode(), "只读从库(" + trimmed + ")不存在");
                }
                if (replica.getTenantId() != null && replica.getTenantId() > 0 && !replica.getTenantId().equals(reqVO.getTenantId())) {
                    throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "只读从库(" + trimmed + ")属于其他租户，禁止跨租户绑定");
                }
            }
        }
        TenantDataSourceBindingDO existing = bindingMapper.selectByTenantId(reqVO.getTenantId());
        // 防误降级护栏：已处于非共享池（分组池/独立库/远端专有库）的租户，禁止直接无迁移降级回共享池，避免数据倒流/脑裂
        if (existing != null
                && !TenantIsolationModeEnum.SHARED_POOL.getCode().equals(existing.getIsolationMode())
                && mode == TenantIsolationModeEnum.SHARED_POOL
                && !Boolean.TRUE.equals(reqVO.getForceDowngrade())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "防误降级拦截：该租户当前运行在独立/分组数据源，直接切回共享池将导致独立库期间业务数据丢失。请优先使用「反向回迁至共享库」功能，或勾选强制切回确认后再保存。");
        }
        if (existing == null) {
            TenantDataSourceBindingDO binding = TenantDataSourceBindingDO.builder()
                    .tenantId(reqVO.getTenantId())
                    .isolationMode(mode.getCode())
                    .primaryDsKey(primaryDsKey)
                    .readonlyDsKeys(reqVO.getReadonlyDsKeys())
                    .rwSplitEnabled(Boolean.TRUE.equals(reqVO.getRwSplitEnabled()))
                    .loadBalanceStrategy(TenantLoadBalanceStrategyEnum.of(reqVO.getLoadBalanceStrategy()).getCode())
                    .masterStickyMs(reqVO.getMasterStickyMs() != null ? reqVO.getMasterStickyMs() : 3000L)
                    .skipTenantLine(Boolean.TRUE.equals(reqVO.getSkipTenantLine()))
                    .readOnly(Boolean.TRUE.equals(reqVO.getReadOnly()))
                    .remark(reqVO.getRemark())
                    .build();
            bindingMapper.insert(binding);
        } else {
            existing.setIsolationMode(mode.getCode());
            existing.setPrimaryDsKey(primaryDsKey);
            existing.setReadonlyDsKeys(reqVO.getReadonlyDsKeys());
            existing.setRwSplitEnabled(Boolean.TRUE.equals(reqVO.getRwSplitEnabled()));
            existing.setLoadBalanceStrategy(TenantLoadBalanceStrategyEnum.of(reqVO.getLoadBalanceStrategy()).getCode());
            existing.setMasterStickyMs(reqVO.getMasterStickyMs() != null ? reqVO.getMasterStickyMs() : 3000L);
            existing.setSkipTenantLine(Boolean.TRUE.equals(reqVO.getSkipTenantLine()));
            existing.setReadOnly(Boolean.TRUE.equals(reqVO.getReadOnly()));
            existing.setRemark(reqVO.getRemark());
            bindingMapper.updateById(existing);
        }
        broadcastRouteEvict(reqVO.getTenantId());
        // 租户数据源或隔离模式切换后，轮换数据纪元并向该租户所有在线 WebSocket 客户端下发强清缓存指令
        if (imSyncResetApi != null) {
            try {
                imSyncResetApi.rotateEpochAndBroadcast(reqVO.getTenantId(), "DATASOURCE_BIND_CHANGED");
            } catch (Exception e) {
                log.warn("[TenantDataSourceService] 数据源切换后广播强清指令失败: tenantId={}, error={}",
                        reqVO.getTenantId(), e.getMessage());
            }
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void toggleTenantReadOnly(Long tenantId, boolean readOnly) {
        TenantDataSourceBindingDO existing = bindingMapper.selectByTenantId(tenantId);
        if (existing == null) {
            TenantDataSourceBindingDO binding = TenantDataSourceBindingDO.builder()
                    .tenantId(tenantId)
                    .isolationMode(TenantIsolationModeEnum.SHARED_POOL.getCode())
                    .primaryDsKey("master")
                    .skipTenantLine(false)
                    .readOnly(readOnly)
                    .build();
            bindingMapper.insert(binding);
        } else {
            existing.setReadOnly(readOnly);
            bindingMapper.updateById(existing);
        }
        broadcastRouteEvict(tenantId);
    }

    @Override
    public TenantDataSourceBindingDO getTenantBinding(Long tenantId) {
        return bindingMapper.selectByTenantId(tenantId);
    }

    @Override
    public List<TenantDataSourceBindingDO> getTenantBindingList() {
        return bindingMapper.selectList();
    }

    private void broadcastRouteEvict(Long tenantId) {
        TenantDataSourceSyncService syncService = syncServiceProvider.getIfAvailable();
        if (syncService != null) {
            syncService.publishEvictRoute(tenantId);
            return;
        }
        TenantDataSourceRouter router = routerProvider.getIfAvailable();
        if (router != null) {
            router.evictRoute(tenantId);
        }
    }

    private void validateDsKeyUnique(String dsKey, Long excludeId) {
        if ("master".equalsIgnoreCase(dsKey)) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "dsKey 不能使用保留关键字 master");
        }
        TenantDataSourceDO exists = dataSourceMapper.selectByDsKey(dsKey);
        if (exists != null && !exists.getId().equals(excludeId)) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "数据源 key(" + dsKey + ")已存在");
        }
    }

    private Set<String> getActiveKeys() {
        TenantDynamicDataSourceManager manager = dataSourceManagerProvider.getIfAvailable();
        return manager != null ? manager.getActiveDynamicDataSourceKeys() : Set.of();
    }

    private TenantDataSourceRespVO toRespVO(TenantDataSourceDO ds, Set<String> activeKeys) {
        TenantRemoteDataSourceGuard guard = remoteGuardProvider.getIfAvailable();
        String cbState = guard != null ? guard.getCircuitBreakerState(ds.getDsKey()) : "CLOSED";
        return TenantDataSourceRespVO.builder()
                .id(ds.getId())
                .tenantId(ds.getTenantId())
                .dsKey(ds.getDsKey())
                .name(ds.getName())
                .dbType(ds.getDbType())
                .jdbcUrl(ds.getJdbcUrl())
                .username(ds.getUsername())
                .networkMode(ds.getNetworkMode())
                .sshHost(ds.getSshHost())
                .sshPort(ds.getSshPort())
                .sshUsername(ds.getSshUsername())
                .remoteDbHost(ds.getRemoteDbHost())
                .remoteDbPort(ds.getRemoteDbPort())
                .sslTrustStorePath(ds.getSslTrustStorePath())
                .maxPoolSize(ds.getMaxPoolSize())
                .minIdle(ds.getMinIdle())
                .connectionTimeoutMs(ds.getConnectionTimeoutMs())
                .socketTimeoutMs(ds.getSocketTimeoutMs())
                .status(ds.getStatus())
                .healthStatus(ds.getHealthStatus())
                .lastCheckTime(ds.getLastCheckTime())
                .lastCheckMessage(ds.getLastCheckMessage())
                .circuitBreakerState(cbState)
                .activeInPool(activeKeys.contains(ds.getDsKey()))
                .boundTenantCount(bindingMapper.selectCountByPrimaryDsKey(ds.getDsKey()))
                .remark(ds.getRemark())
                .createTime(ds.getCreateTime())
                .build();
    }

}
