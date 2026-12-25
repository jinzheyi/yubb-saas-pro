package com.shengyu.module.platform.framework.tenant;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.tenant.core.datasource.*;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceDO;
import com.shengyu.module.platform.dal.mysql.datasource.TenantDataSourceBindingMapper;
import com.shengyu.module.platform.dal.mysql.datasource.TenantDataSourceMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.List;

/**
 * platform 模块对 shengyu-core 多租户动态数据源路由 SPI 的适配器实现
 *
 * @author 圣钰科技
 */
@Component
@RequiredArgsConstructor
public class PlatformTenantDataSourceRouteProvider implements TenantDataSourceRouteProvider {

    private final TenantDataSourceBindingMapper bindingMapper;
    private final TenantDataSourceMapper dataSourceMapper;
    private final TenantDataSourceCrypto crypto;

    @Override
    @MasterDS
    public TenantDataSourceRoute getRoute(Long tenantId) {
        TenantDataSourceBindingDO binding = bindingMapper.selectByTenantId(tenantId);
        if (binding == null) {
            return null;
        }
        TenantDbTypeEnum dbType = TenantDbTypeEnum.MYSQL;
        if (!"master".equals(binding.getPrimaryDsKey())) {
            TenantDataSourceDO ds = dataSourceMapper.selectByDsKey(binding.getPrimaryDsKey());
            if (ds != null && ds.getDbType() != null) {
                dbType = TenantDbTypeEnum.of(ds.getDbType());
            }
        }
        List<String> replicaKeys = StrUtil.isNotBlank(binding.getReadonlyDsKeys())
                ? StrUtil.splitTrim(binding.getReadonlyDsKeys(), ',')
                : Collections.emptyList();
        return TenantDataSourceRoute.builder()
                .tenantId(tenantId)
                .isolationMode(TenantIsolationModeEnum.of(binding.getIsolationMode()))
                .dsKey(binding.getPrimaryDsKey())
                .readOnlyDsKeys(replicaKeys)
                .rwSplitEnabled(Boolean.TRUE.equals(binding.getRwSplitEnabled()) && !replicaKeys.isEmpty())
                .loadBalanceStrategy(TenantLoadBalanceStrategyEnum.of(binding.getLoadBalanceStrategy()))
                .masterStickyMs(binding.getMasterStickyMs() != null ? binding.getMasterStickyMs() : 3000L)
                .skipTenantLine(Boolean.TRUE.equals(binding.getSkipTenantLine()))
                .readOnly(Boolean.TRUE.equals(binding.getReadOnly()))
                .dbType(dbType)
                .build();
    }

    @Override
    @MasterDS
    public TenantDataSourceConfig loadDataSourceConfig(String dsKey) {
        TenantDataSourceDO ds = dataSourceMapper.selectByDsKey(dsKey);
        if (ds == null || !CommonStatusEnum.ENABLE.getStatus().equals(ds.getStatus())) {
            return null;
        }
        return TenantDataSourceConfig.builder()
                .dsKey(ds.getDsKey())
                .dbType(TenantDbTypeEnum.of(ds.getDbType()))
                .jdbcUrl(ds.getJdbcUrl())
                .username(ds.getUsername())
                .password(crypto.decrypt(ds.getPasswordCipher()))
                .maxPoolSize(ds.getMaxPoolSize())
                .minIdle(ds.getMinIdle())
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
    }

}
