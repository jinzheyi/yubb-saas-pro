package com.shengyu.module.platform.service.oauth2;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2ClientDO;
import com.shengyu.module.platform.dal.mysql.oauth2.OAuth2ClientMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PlatformOAuth2ClientServiceImplTest {

    private PlatformOAuth2ClientServiceImpl clientService;

    @Mock
    private OAuth2ClientMapper oauth2ClientMapper;

    @BeforeEach
    void setUp() {
        clientService = new PlatformOAuth2ClientServiceImpl() {
            @Override
            public PlatformOAuth2ClientDO getOAuth2ClientFromCache(String clientId) {
                return oauth2ClientMapper.selectByClientId(clientId);
            }

            @Override
            public PlatformOAuth2ClientDO validOAuthClientFromCache(String clientId, String clientSecret,
                                                                    String authorizedGrantType,
                                                                    java.util.Collection<String> scopes,
                                                                    String redirectUri) {
                return super.validOAuthClientFromCache(clientId, clientSecret, authorizedGrantType, scopes, redirectUri);
            }
        };
        ReflectionTestUtils.setField(clientService, "oauth2ClientMapper", oauth2ClientMapper);
    }

    @Test
    void testValidRedirectUriBlocksPrefixBypass() {
        PlatformOAuth2ClientDO client = new PlatformOAuth2ClientDO();
        client.setClientId("erp-app");
        client.setSecret("sec");
        client.setStatus(CommonStatusEnum.ENABLE.getStatus());
        client.setAuthorizedGrantTypes(Collections.singletonList("authorization_code"));
        client.setScopes(Arrays.asList("user.read", "user.write"));
        client.setRedirectUris(Collections.singletonList("https://erp.example.com"));

        // 使用 ReflectionTestUtils 直接验证 isRedirectUriMatched 与 validOAuthClientFromCache 逻辑
        assertTrue(Boolean.TRUE.equals(ReflectionTestUtils.invokeMethod(
                clientService, "isRedirectUriMatched",
                "https://erp.example.com/sso/callback", client.getRedirectUris())));

        // 恶意子域/前缀拼接必须拦截
        assertFalse(Boolean.TRUE.equals(ReflectionTestUtils.invokeMethod(
                clientService, "isRedirectUriMatched",
                "https://erp.example.com.evil.com/callback", client.getRedirectUris())));
    }
}
