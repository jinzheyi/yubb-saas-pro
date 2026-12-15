package com.shengyu.module.platform.service.auth;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.platform.api.sms.SmsCodeApi;
import com.shengyu.module.platform.api.sms.dto.code.SmsCodeUseReqDTO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthLoginRespVO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthSmsLoginReqVO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2AccessTokenDO;
import com.shengyu.module.platform.dal.dataobject.user.PlatformUserDO;
import com.shengyu.module.platform.service.logger.PlatformLoginLogService;
import com.shengyu.module.platform.service.oauth2.PlatformOAuth2TokenService;
import com.shengyu.module.platform.service.user.PlatformUserService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PlatformAuthServiceImplTest {

    @InjectMocks
    private PlatformAuthServiceImpl platformAuthService;

    @Mock
    private PlatformUserService platformUserService;
    @Mock
    private PlatformLoginLogService platformLoginLogService;
    @Mock
    private PlatformOAuth2TokenService oauth2TokenServicePlatform;
    @Mock
    private SmsCodeApi smsCodeApi;

    @Test
    void testSmsLoginVerifiesCodeAndRejectsDisabledUser() {
        AuthSmsLoginReqVO reqVO = new AuthSmsLoginReqVO();
        reqVO.setMobile("13800138000");
        reqVO.setCode("123456");

        PlatformUserDO disabledUser = new PlatformUserDO();
        disabledUser.setId(1L);
        disabledUser.setStatus(CommonStatusEnum.DISABLE.getStatus());
        when(platformUserService.getUserByMobile("13800138000")).thenReturn(disabledUser);

        assertThrows(ServiceException.class, () -> platformAuthService.smsLogin(reqVO));
        verify(smsCodeApi).useSmsCode(any(SmsCodeUseReqDTO.class));
    }

    @Test
    void testSmsLoginEnabledUserSuccess() {
        AuthSmsLoginReqVO reqVO = new AuthSmsLoginReqVO();
        reqVO.setMobile("13800138001");
        reqVO.setCode("654321");

        PlatformUserDO enabledUser = new PlatformUserDO();
        enabledUser.setId(2L);
        enabledUser.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(platformUserService.getUserByMobile("13800138001")).thenReturn(enabledUser);

        PlatformOAuth2AccessTokenDO tokenDO = new PlatformOAuth2AccessTokenDO();
        tokenDO.setAccessToken("plat-token-1");
        when(oauth2TokenServicePlatform.createAccessToken(eq(2L), anyInt(), anyString(), isNull()))
                .thenReturn(tokenDO);

        AuthLoginRespVO resp = platformAuthService.smsLogin(reqVO);
        assertEquals("plat-token-1", resp.getAccessToken());
        verify(smsCodeApi).useSmsCode(any(SmsCodeUseReqDTO.class));
    }
}
