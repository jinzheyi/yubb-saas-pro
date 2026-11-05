package com.shengyu.module.system.framework.security;

import com.shengyu.framework.security.core.token.AccessToken;
import com.shengyu.framework.security.core.token.AccessTokenVerifier;
import com.shengyu.module.system.api.oauth2.OAuth2TokenApi;
import com.shengyu.module.system.api.oauth2.dto.OAuth2AccessTokenCheckRespDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Primary;
import org.springframework.stereotype.Component;

/**
 * system 模块对核心令牌校验端口的适配器。
 */
@Component
@Primary
@RequiredArgsConstructor
public class SystemAccessTokenVerifier implements AccessTokenVerifier {

    private final OAuth2TokenApi oauth2TokenApi;

    @Override
    public AccessToken verify(String token) {
        OAuth2AccessTokenCheckRespDTO accessToken = oauth2TokenApi.checkAccessToken(token);
        if (accessToken == null) {
            return null;
        }
        return new AccessToken(accessToken.getUserId(), accessToken.getUserType(), accessToken.getTenantId(),
                accessToken.getScopes(), accessToken.getNickname());
    }

}
