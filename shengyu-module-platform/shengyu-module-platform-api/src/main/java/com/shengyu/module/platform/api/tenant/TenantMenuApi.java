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

    /**
     * 获得权限对应菜单所归属的插件编码列表（tenant_menu.plug_app_sn，供插件权益防线使用）
     *
     * @param permission 权限标识
     * @return 插件编码列表，菜单未归属插件时为空列表
     */
    List<String> getPlugSnListByPermissionFromCache(String permission);

}
