package com.shengyu.module.system.framework.security;

import com.shengyu.framework.security.core.service.SystemPermissionChecker;
import com.shengyu.module.system.api.permission.PermissionApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * system 模块对核心权限校验端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class SystemPermissionCheckerAdapter implements SystemPermissionChecker {

    private final PermissionApi permissionApi;

    @Override
    public boolean hasAnyPermissions(Long userId, String... permissions) {
        return permissionApi.hasAnyPermissions(userId, permissions);
    }

    @Override
    public boolean hasAnyRoles(Long userId, String... roles) {
        return permissionApi.hasAnyRoles(userId, roles);
    }

}
