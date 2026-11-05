package com.shengyu.framework.security.core.service;

/**
 * 权限校验端口，由业务模块适配其自身的权限模型。
 */
public interface PermissionChecker {

    boolean hasAnyPermissions(Long userId, String... permissions);

    boolean hasAnyRoles(Long userId, String... roles);

}
