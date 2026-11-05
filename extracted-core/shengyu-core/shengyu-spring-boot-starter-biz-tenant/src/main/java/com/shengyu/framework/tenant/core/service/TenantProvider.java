package com.shengyu.framework.tenant.core.service;

import java.util.List;

/**
 * 多租户数据提供端口。
 *
 * <p>核心只定义租户校验所需的能力，具体租户存储和业务 API 由接入方实现。</p>
 */
public interface TenantProvider {

    /**
     * 获得全部有效租户编号。
     *
     * @return 租户编号列表
     */
    List<Long> getTenantIds();

    /**
     * 校验租户是否有效。
     *
     * @param tenantId 租户编号
     */
    void validateTenant(Long tenantId);

}
