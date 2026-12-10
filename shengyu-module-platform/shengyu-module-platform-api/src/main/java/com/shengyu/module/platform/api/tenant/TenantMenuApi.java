package com.shengyu.module.platform.api.tenant;

import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuListReqDTO;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuRespDTO;
import java.util.List;

/**
 * 租户菜单API接口
 *
 * @author 圣钰科技
 * @since 2022/8/5
 */
public interface TenantMenuApi {

    /**
     * 提供租户选择菜单的接口
     * @param reqDTO
     * @return
     */
    List<TenantMenuRespDTO> getTenantMenuList(TenantMenuListReqDTO reqDTO);

    /**
     * 获得权限对应的菜单数组
     *
     * @param permission 权限标识
     * @return 数组
     */
    List<Long> getMenuIdListByPermissionFromCache(String permission);

}
