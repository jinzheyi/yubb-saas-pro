package com.shengyu.module.platform.framework.tenant;

import com.shengyu.framework.tenant.core.service.TenantProvider;
import com.shengyu.module.platform.api.tenant.TenantApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * platform 对核心多租户端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformTenantProvider implements TenantProvider {

    private final TenantApi tenantApi;

    @Override
    public List<Long> getTenantIds() {
        return tenantApi.getTenantIdList();
    }

    @Override
    public void validateTenant(Long tenantId) {
        tenantApi.validateTenant(tenantId);
    }

}
