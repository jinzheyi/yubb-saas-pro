package com.shengyu.module.platform.framework.security;

import com.shengyu.framework.security.core.service.PlatformPermissionChecker;
import com.shengyu.module.platform.api.permission.PlatformPermissionApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * platform 模块对核心权限校验端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformPermissionCheckerAdapter implements PlatformPermissionChecker {

    private final PlatformPermissionApi permissionApi;

    @Override
    public boolean hasAnyPermissions(Long userId, String... permissions) {
        return permissionApi.hasAnyPermissions(userId, permissions);
    }

    @Override
    public boolean hasAnyRoles(Long userId, String... roles) {
        return permissionApi.hasAnyRoles(userId, roles);
    }

}
