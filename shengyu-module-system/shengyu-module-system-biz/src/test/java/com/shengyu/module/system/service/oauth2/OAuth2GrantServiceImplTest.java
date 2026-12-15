package com.shengyu.module.system.service.oauth2;

import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2CodeDO;
import com.shengyu.module.system.service.auth.AdminAuthService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class OAuth2GrantServiceImplTest {

    @InjectMocks
    private OAuth2GrantServiceImpl oauth2GrantService;

    @Mock
    private OAuth2TokenService oauth2TokenService;
    @Mock
    private OAuth2CodeService oauth2CodeService;
    @Mock
    private AdminAuthService adminAuthService;

    @AfterEach
    void tearDown() {
        TenantContextHolder.clear();
    }

    @Test
    void testGrantAuthorizationCodeWithNullStateAndTenantRestore() {
        // 模拟 /oauth2/token 在 tenant.ignore-urls 下无 tenantId 上下文
        TenantContextHolder.setIgnore(true);
        TenantContextHolder.setTenantId(null);

        OAuth2CodeDO codeDO = new OAuth2CodeDO();
        codeDO.setCode("auth-code-1");
        codeDO.setClientId("erp-client");
        codeDO.setRedirectUri("https://erp.example.com/callback");
        codeDO.setState(null);
        codeDO.setUserId(10L);
        codeDO.setUserType(UserTypeEnum.ADMIN.getValue());
        codeDO.setScopes(Collections.singletonList("user.read"));
        codeDO.setTenantId(888L);

        when(oauth2CodeService.consumeAuthorizationCode("auth-code-1")).thenReturn(codeDO);

        AtomicReference<Long> capturedTenantId = new AtomicReference<>();
        OAuth2AccessTokenDO expectedToken = new OAuth2AccessTokenDO();
        expectedToken.setAccessToken("access-123");
        when(oauth2TokenService.createAccessToken(eq(10L), eq(UserTypeEnum.ADMIN.getValue()),
                eq("erp-client"), anyList())).thenAnswer(inv -> {
            capturedTenantId.set(TenantContextHolder.getTenantId());
            return expectedToken;
        });

        OAuth2AccessTokenDO result = oauth2GrantService.grantAuthorizationCodeForAccessToken(
                "erp-client", "auth-code-1", "https://erp.example.com/callback", null);

        assertEquals("access-123", result.getAccessToken());
        assertEquals(888L, capturedTenantId.get(), "签发 Token 时应从授权码恢复租户上下文");
    }
}
