package com.shengyu.module.system.service.auth;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.infra.api.config.ConfigApi;
import com.shengyu.module.system.controller.admin.auth.vo.TenantLoginConfigRespVO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.shengyu.module.system.service.register.AppEmailVerificationService;
import com.shengyu.module.system.service.user.SaasUserService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminAuthServiceLoginConfigTest {

    @InjectMocks
    private AdminAuthServiceImpl adminAuthService;

    @Mock
    private ConfigApi configApi;
    @Mock
    private SaasUserService saasUserService;
    @Mock
    private AppEmailVerificationService appEmailVerificationService;

    @Test
    void testGetTenantLoginConfigDefaultEmailFirst() {
        when(configApi.getConfigValueByKey("tenant.login.config")).thenReturn(null);

        TenantLoginConfigRespVO config = adminAuthService.getTenantLoginConfig();
        assertEquals("email", config.getPrimaryLoginMode());
        assertTrue(config.getEnableEmailLogin());
        assertFalse(config.getEnableSmsLogin());
        assertEquals("email", config.getResetPasswordMode());
        assertEquals("email", config.getRegisterMode());
    }

    @Test
    void testGetTenantLoginConfigFromJson() {
        when(configApi.getConfigValueByKey("tenant.login.config"))
                .thenReturn("{\"primaryLoginMode\":\"mobile\",\"enableSmsLogin\":true,\"resetPasswordMode\":\"mobile\"}");

        TenantLoginConfigRespVO config = adminAuthService.getTenantLoginConfig();
        assertEquals("mobile", config.getPrimaryLoginMode());
        assertTrue(config.getEnableSmsLogin());
        assertEquals("mobile", config.getResetPasswordMode());
    }

    @Test
    void testSendResetEmailCodeSuccessAndNotFound() {
        when(saasUserService.getUserByUsername("user@example.com")).thenReturn(new SaasUserDO());
        adminAuthService.sendResetEmailCode("  User@Example.com ");
        verify(appEmailVerificationService).sendCode("user@example.com", AppEmailVerificationService.SCENE_RESET_PASSWORD);

        when(saasUserService.getUserByUsername("missing@example.com")).thenReturn(null);
        assertThrows(ServiceException.class, () -> adminAuthService.sendResetEmailCode("missing@example.com"));
    }

    @Test
    void testResetPasswordByEmailSuccess() {
        SaasUserDO user = new SaasUserDO();
        user.setId(55L);
        when(saasUserService.getUserByUsername("user@example.com")).thenReturn(user);

        adminAuthService.resetPasswordByEmail("User@Example.com", "123456", "newPass123");

        verify(appEmailVerificationService).verifyCode("user@example.com", "123456",
                AppEmailVerificationService.SCENE_RESET_PASSWORD);
        verify(saasUserService).updateUserPassword(55L, "newPass123");
    }
}
