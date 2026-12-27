package com.shengyu.module.system.service.auth;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.api.logger.LoginLogApi;
import com.shengyu.module.platform.api.sms.SmsCodeApi;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.service.logger.LoginLogService;
import com.shengyu.module.system.service.tenant.TenantService;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToTenantReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.controller.app.auth.vo.AppAuthSmsLoginReqVO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.shengyu.module.system.mq.producer.im.ImSessionRevokeProducer;
import com.shengyu.module.system.service.im.ImSyncEpochService;
import com.shengyu.module.system.service.oauth2.OAuth2TokenService;
import com.shengyu.module.system.service.user.AdminUserService;
import com.shengyu.module.system.service.user.SaasUserService;
import jakarta.validation.ConstraintViolation;
import jakarta.validation.Validation;
import jakarta.validation.Validator;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;

import java.time.LocalDateTime;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AppAuthSmsAndTenantSwitchTest {

    @InjectMocks
    private AdminAuthServiceImpl adminAuthService;

    @Mock
    private AdminUserService adminUserService;
    @Mock
    private SaasUserService saasUserService;
    @Mock
    private TenantService tenantService;
    @Mock
    private OAuth2TokenService oauth2TokenService;
    @Mock
    private LoginLogApi loginLogApi;
    @Mock
    private LoginLogService loginLogService;
    @Mock
    private SmsCodeApi smsCodeApi;
    @Mock
    private ImSyncEpochService imSyncEpochService;
    @Mock
    private ImSessionRevokeProducer imSessionRevokeProducer;

    private final Validator validator = Validation.buildDefaultValidatorFactory().getValidator();

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
        TenantContextHolder.clear();
    }

    @Test
    void testAppSmsLoginRequiresDeviceIdAndValidMobile() {
        AppAuthSmsLoginReqVO missingDevice = new AppAuthSmsLoginReqVO();
        missingDevice.setMobile("13800138000");
        missingDevice.setCode("123456");
        missingDevice.setDeviceType(3);
        missingDevice.setDeviceId("");

        Set<ConstraintViolation<AppAuthSmsLoginReqVO>> violations = validator.validate(missingDevice);
        assertTrue(violations.stream().anyMatch(v -> "deviceId".equals(v.getPropertyPath().toString())));

        AppAuthSmsLoginReqVO valid = new AppAuthSmsLoginReqVO();
        valid.setMobile("13800138000");
        valid.setCode("123456");
        valid.setDeviceType(3);
        valid.setDeviceId("android-device-001");
        valid.setClientVersion("1.0.0");
        assertTrue(validator.validate(valid).isEmpty());
    }

    @Test
    void testToTenantSwitchesUserIdAndBroadcastsSyncReset() {
        com.shengyu.framework.security.core.LoginUser loginUser = new com.shengyu.framework.security.core.LoginUser();
        loginUser.setId(101L);
        loginUser.setUserType(2);
        loginUser.setTenantId(1L);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(loginUser, null));
        TenantContextHolder.setTenantId(1L);

        TenantRespDTO targetTenant = new TenantRespDTO();
        targetTenant.setId(200L);
        targetTenant.setName("TargetTenant");
        targetTenant.setStatus(CommonStatusEnum.ENABLE.getStatus());
        targetTenant.setExpireTime(LocalDateTime.now().plusDays(30));
        when(tenantService.getTenantById(200L)).thenReturn(targetTenant);

        UserRespVO oldUser = new UserRespVO();
        oldUser.setId(101L);
        oldUser.setSaasUserId(9001L);
        when(adminUserService.getUser(101L)).thenReturn(oldUser);

        SaasUserDO saasUser = new SaasUserDO();
        saasUser.setId(9001L);
        saasUser.setUsername("zhangsan");
        when(saasUserService.getUser(9001L)).thenReturn(saasUser);

        AdminUserDO targetAdminUser = new AdminUserDO();
        targetAdminUser.setId(202L);
        targetAdminUser.setTenantId(200L);
        targetAdminUser.setSaasUserId(9001L);
        targetAdminUser.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(adminUserService.getUserBySaasUserId(9001L)).thenReturn(targetAdminUser);

        OAuth2AccessTokenDO removedToken = new OAuth2AccessTokenDO();
        removedToken.setAccessToken("old-token");
        removedToken.setUserId(101L);
        removedToken.setUserType(2);
        when(oauth2TokenService.removeAccessToken("old-token")).thenReturn(removedToken);

        OAuth2AccessTokenDO newToken = new OAuth2AccessTokenDO();
        newToken.setUserId(202L);
        newToken.setAccessToken("new-token");
        newToken.setRefreshToken("new-refresh");
        newToken.setExpiresTime(LocalDateTime.now().plusHours(2));
        when(oauth2TokenService.createAccessToken(eq(202L), anyInt(), anyString(), isNull()))
                .thenReturn(newToken);

        ToTenantReqVO reqVO = new ToTenantReqVO();
        reqVO.setId("200");
        AuthLoginRespVO resp = adminAuthService.toTenant(reqVO, "old-token");

        assertEquals(202L, resp.getUserId());
        assertEquals("new-token", resp.getAccessToken());
        verify(imSyncEpochService).broadcastResetToUser(1L, 101L, "TENANT_SWITCH");
    }
}
