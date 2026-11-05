package com.shengyu.module.platform.framework.security;

import com.shengyu.framework.security.core.token.AccessToken;
import com.shengyu.module.platform.api.oauth2.PlatformOAuth2TokenApi;
import com.shengyu.module.platform.api.oauth2.dto.OAuth2AccessTokenCheckRespDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * platform 模块对平台令牌校验端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformAccessTokenVerifierAdapter implements com.shengyu.framework.security.core.token.PlatformAccessTokenVerifier {

    private final PlatformOAuth2TokenApi oauth2TokenApi;

    @Override
    public AccessToken verify(String token) {
        OAuth2AccessTokenCheckRespDTO accessToken = oauth2TokenApi.checkAccessToken(token);
        if (accessToken == null) {
            return null;
        }
        return new AccessToken(accessToken.getUserId(), accessToken.getUserType(), null,
                accessToken.getScopes(), accessToken.getNickname());
    }

}
