package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.extra.spring.SpringUtil;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.service.SecurityFrameworkService;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;

import java.util.Objects;

/**
 * BPM 用户会话工具类
 *
 * @author 圣钰科技
 */
public class UserSession {

    /**
     * 获取当前登录用户
     */
    public static LoginUser getLoginUser() {
        return SecurityFrameworkUtils.getLoginUser();
    }

    public static Long getLoginUserId() {
        return SecurityFrameworkUtils.getLoginUserId();
    }

    public static String getLoginUserIdStr() {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        return userId != null ? String.valueOf(userId) : null;
    }

    public static boolean hasPermission(String permission) {
        if (permission == null || permission.isEmpty()) {
            return false;
        }
        try {
            if (SpringUtil.getApplicationContext() == null) {
                return false;
            }
            SecurityFrameworkService ss = SpringUtil.getBean("ss", SecurityFrameworkService.class);
            return ss != null && ss.hasPermission(permission);
        } catch (Exception ignored) {
            return false;
        }
    }

    public static boolean hasAnyRoles(String... roles) {
        if (roles == null || roles.length == 0) {
            return false;
        }
        try {
            if (SpringUtil.getApplicationContext() == null) {
                return false;
            }
            SecurityFrameworkService ss = SpringUtil.getBean("ss", SecurityFrameworkService.class);
            return ss != null && ss.hasAnyRoles(roles);
        } catch (Exception ignored) {
            return false;
        }
    }

    public static boolean isAdmin(String id) {
        if (Objects.equals("0", id) || Objects.equals("1", id)) {
            return true;
        }
        LoginUser loginUser = getLoginUser();
        if (loginUser != null && Objects.equals(String.valueOf(loginUser.getId()), id)) {
            return hasAnyRoles("super_admin", "tenant_admin") || hasPermission("bpm:model:update");
        }
        return false;
    }

    public static boolean hasMonitorPermission() {
        LoginUser loginUser = getLoginUser();
        if (loginUser == null || loginUser.getId() == null) {
            return false;
        }
        if (isAdmin(String.valueOf(loginUser.getId()))) {
            return true;
        }
        return hasPermission("bpm:monitor:query");
    }
}
