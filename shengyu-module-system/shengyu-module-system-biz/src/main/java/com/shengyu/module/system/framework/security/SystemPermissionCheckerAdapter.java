package com.shengyu.module.system.framework.security;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.security.core.service.SystemPermissionChecker;
import com.shengyu.module.platform.api.tenant.TenantMenuApi;
import com.shengyu.module.system.api.permission.PermissionApi;
import com.shengyu.module.system.api.plug.PlugTenantApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * system 模块对核心权限校验端口的适配器。
 * <p>
 * 在 RBAC 权限校验通过后，追加「插件权益防线」：权限所归属的菜单若标记了插件编码
 * （tenant_menu.dimension = PLUG 且 plug_app_sn 非空），则要求当前租户已购买且授权有效。
 * <p>
 * 设计要点：
 * 1. 无需逐个 Controller 铺设 @ss.hasAllPlugApp 注解——插件菜单在租户菜单维度天然携带归属，
 *    权限判断即权益判断，杜绝「菜单隐藏但接口放行」的漏洞；
 * 2. 未归属插件的菜单（dimension = 0 / plug_app_sn 为空）不受影响，内置功能零成本放行；
 * 3. 平台将某个菜单标记为插件维度时，防线自动生效。
 */
@Component
@RequiredArgsConstructor
public class SystemPermissionCheckerAdapter implements SystemPermissionChecker {

    private final PermissionApi permissionApi;

    private final TenantMenuApi tenantMenuApi;

    private final PlugTenantApi plugTenantApi;

    @Override
    public boolean hasAnyPermissions(Long userId, String... permissions) {
        if (!permissionApi.hasAnyPermissions(userId, permissions)) {
            return false;
        }
        // RBAC 通过后，校验权限归属的插件权益（未购买/租户停用/平台停用/已到期 时抛业务异常，由全局异常处理器返回友好提示）
        checkPlugAuthorization(userId, permissions);
        return true;
    }

    @Override
    public boolean hasAnyRoles(Long userId, String... roles) {
        return permissionApi.hasAnyRoles(userId, roles);
    }

    /**
     * 校验权限所归属菜单的插件授权有效性。
     * <p>
     * 逐个 permission 检查：permission 对应菜单归属插件且租户授权无效时，
     * {@link PlugTenantApi#hasAllPlugApp} 抛出业务异常终止请求。
     */
    private void checkPlugAuthorization(Long userId, String... permissions) {
        for (String permission : permissions) {
            List<String> plugSns = tenantMenuApi.getPlugSnListByPermissionFromCache(permission);
            if (CollUtil.isNotEmpty(plugSns)) {
                plugTenantApi.hasAllPlugApp(userId, plugSns.toArray(new String[0]));
            }
        }
    }

}
