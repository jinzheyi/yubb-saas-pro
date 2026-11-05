package com.shengyu.framework.security.core.token;

import java.util.List;

/**
 * 已校验的访问令牌信息。
 */
public final class AccessToken {

    private final Long userId;
    private final Integer userType;
    private final Long tenantId;
    private final List<String> scopes;
    private final String nickname;

    public AccessToken(Long userId, Integer userType, Long tenantId, List<String> scopes, String nickname) {
        this.userId = userId;
        this.userType = userType;
        this.tenantId = tenantId;
        this.scopes = scopes;
        this.nickname = nickname;
    }

    public Long getUserId() {
        return userId;
    }

    public Integer getUserType() {
        return userType;
    }

    public Long getTenantId() {
        return tenantId;
    }

    public List<String> getScopes() {
        return scopes;
    }

    public String getNickname() {
        return nickname;
    }

}
