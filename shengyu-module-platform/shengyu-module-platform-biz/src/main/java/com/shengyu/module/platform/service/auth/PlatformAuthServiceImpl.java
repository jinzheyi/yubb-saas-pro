package com.shengyu.module.platform.service.auth;

import cn.hutool.core.util.ObjectUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.enums.sms.SmsSceneEnum;
import com.shengyu.framework.common.util.monitor.TracerUtils;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.common.util.servlet.ServletUtils;
import com.shengyu.framework.common.util.validation.ValidationUtils;
import com.shengyu.module.platform.api.logger.dto.PlatformLoginLogCreateReqDTO;
import com.shengyu.module.platform.controller.platform.auth.vo.*;
import com.shengyu.module.platform.convert.auth.AuthConvert;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2AccessTokenDO;
import com.shengyu.module.platform.dal.dataobject.user.PlatformUserDO;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.framework.common.enums.logger.LoginResultEnum;
import com.shengyu.framework.common.enums.oauth2.OAuth2ClientConstants;
import com.shengyu.module.platform.service.logger.PlatformLoginLogService;
import com.shengyu.module.platform.service.oauth2.PlatformOAuth2TokenService;
import com.shengyu.module.platform.service.user.PlatformUserService;
import com.shengyu.module.platform.api.sms.SmsCodeApi;
import com.shengyu.module.platform.api.sms.dto.code.SmsCodeSendReqDTO;
import com.shengyu.module.platform.api.sms.dto.code.SmsCodeUseReqDTO;
import com.xingyuv.captcha.model.common.ResponseModel;
import com.xingyuv.captcha.model.vo.CaptchaVO;
import com.xingyuv.captcha.service.CaptchaService;
import com.google.common.annotations.VisibleForTesting;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import jakarta.validation.Validator;
import java.util.Objects;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.framework.common.util.servlet.ServletUtils.getClientIP;
import static com.shengyu.module.system.enums.ErrorCodeConstants.*;

/**
 * Auth Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class PlatformAuthServiceImpl implements PlatformAuthService {

    @Resource
    private PlatformUserService platformUserService;
    @Resource
    private PlatformLoginLogService platformLoginLogService;
    @Resource
    private PlatformOAuth2TokenService oauth2TokenServicePlatform;
    @Resource
    private Validator validator;
    @Resource
    private CaptchaService captchaService;
    @Resource
    private SmsCodeApi smsCodeApi;
    @Resource
    private com.shengyu.module.infra.api.config.ConfigApi configApi;
    @Resource
    private org.springframework.data.redis.core.StringRedisTemplate stringRedisTemplate;
    @Resource
    private com.shengyu.module.platform.api.mail.MailSendApi mailSendApi;
    @Resource
    private com.shengyu.module.platform.service.social.SocialUserService socialUserService;

    private static final String RESET_PWD_EMAIL_CODE_PREFIX = "platform:auth:reset-pwd:email-code:";
    private static final String RESET_PWD_EMAIL_LOCK_PREFIX = "platform:auth:reset-pwd:email-lock:";

    /**
     * 验证码的开关，默认为 true
     */
    @Value("${shengyu.captcha.enable}")
    private Boolean captchaEnable;

    @Override
    public PlatformUserDO authenticate(String username, String password) {
        final LoginLogTypeEnum logTypeEnum = LoginLogTypeEnum.LOGIN_USERNAME;
        // 校验账号是否存在
        PlatformUserDO user = platformUserService.getUserByUsername(username);
        if (user == null) {
            createLoginLog(null, username, logTypeEnum, LoginResultEnum.BAD_CREDENTIALS);
            throw exception(AUTH_LOGIN_BAD_CREDENTIALS);
        }
        if (!platformUserService.isPasswordMatch(password, user.getPassword())) {
            createLoginLog(user.getId(), username, logTypeEnum, LoginResultEnum.BAD_CREDENTIALS);
            throw exception(AUTH_LOGIN_BAD_CREDENTIALS);
        }
        // 校验是否禁用
        if (ObjectUtil.notEqual(user.getStatus(), CommonStatusEnum.ENABLE.getStatus())) {
            createLoginLog(user.getId(), username, logTypeEnum, LoginResultEnum.USER_DISABLED);
            throw exception(AUTH_LOGIN_USER_DISABLED);
        }
        return user;
    }

    @Override
    public com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PlatformLoginConfigVO getPlatformLoginConfig() {
        String raw = configApi.getConfigValueByKey(
                com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PLATFORM_CONFIG_KEY);
        com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PlatformLoginConfigVO vo =
                cn.hutool.core.util.StrUtil.isNotBlank(raw)
                        ? com.shengyu.framework.common.util.json.JsonUtils.parseObject(
                                raw,
                                com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PlatformLoginConfigVO.class)
                        : null;
        if (vo == null) {
            vo = new com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PlatformLoginConfigVO();
        }
        if (vo.getCaptchaEnable() == null) {
            vo.setCaptchaEnable(Boolean.TRUE.equals(captchaEnable));
        }
        return vo;
    }

    @Override
    public AuthLoginRespVO login(AuthLoginReqVO reqVO) {
        // 校验验证码
        validateCaptcha(reqVO);

        // 使用账号密码，进行登录
        PlatformUserDO user = authenticate(reqVO.getUsername(), reqVO.getPassword());

        // 如果 socialType 非空，说明需要绑定社交用户
        if (reqVO.getSocialType() != null) {
            socialUserService.bindSocialUser(new com.shengyu.module.platform.api.social.dto.SocialUserBindReqDTO(
                    user.getId(), getUserType().getValue(),
                    reqVO.getSocialType(), reqVO.getSocialCode(), reqVO.getSocialState()));
        }

        // 创建 Token 令牌，记录登录日志
        return createTokenAfterLoginSuccess(user.getId(), reqVO.getUsername(), LoginLogTypeEnum.LOGIN_USERNAME);
    }

    @Override
    public AuthLoginRespVO socialLogin(AuthSocialLoginReqVO reqVO) {
        // 使用 code 授权码进行社交登录，获得绑定的平台用户编号
        com.shengyu.module.platform.api.social.dto.SocialUserRespDTO socialUser = socialUserService.getSocialUserByCode(
                getUserType().getValue(), reqVO.getType(), reqVO.getCode(), reqVO.getState());
        if (socialUser == null || socialUser.getSaasUserId() == null) {
            throw exception(AUTH_THIRD_LOGIN_NOT_BIND);
        }
        PlatformUserDO user = platformUserService.getUser(socialUser.getSaasUserId());
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        if (ObjectUtil.notEqual(user.getStatus(), CommonStatusEnum.ENABLE.getStatus())) {
            createLoginLog(user.getId(), user.getUsername(), LoginLogTypeEnum.LOGIN_SOCIAL, LoginResultEnum.USER_DISABLED);
            throw exception(AUTH_LOGIN_USER_DISABLED);
        }
        return createTokenAfterLoginSuccess(user.getId(), user.getUsername(), LoginLogTypeEnum.LOGIN_SOCIAL);
    }

    @Override
    public void sendSmsCode(AuthSmsSendReqVO reqVO) {
        // 登录场景，验证是否存在
        if (platformUserService.getUserByMobile(reqVO.getMobile()) == null) {
            throw exception(AUTH_MOBILE_NOT_EXISTS);
        }
        // 发送验证码
        SmsCodeSendReqDTO sendReqDTO = new SmsCodeSendReqDTO()
                .setMobile(reqVO.getMobile())
                .setScene(reqVO.getScene())
                .setCreateIp(getClientIP());
        smsCodeApi.sendSmsCode(sendReqDTO);
    }

    @Override
    public AuthLoginRespVO smsLogin(AuthSmsLoginReqVO reqVO) {
        // 校验验证码
        SmsCodeUseReqDTO useReqDTO = new SmsCodeUseReqDTO()
                .setMobile(reqVO.getMobile())
                .setScene(SmsSceneEnum.ADMIN_MEMBER_LOGIN.getScene())
                .setCode(reqVO.getCode())
                .setUsedIp(getClientIP());
        smsCodeApi.useSmsCode(useReqDTO);

        // 获得用户信息
        PlatformUserDO user = platformUserService.getUserByMobile(reqVO.getMobile());
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        // 校验是否禁用
        if (ObjectUtil.notEqual(user.getStatus(), CommonStatusEnum.ENABLE.getStatus())) {
            createLoginLog(user.getId(), reqVO.getMobile(), LoginLogTypeEnum.LOGIN_MOBILE, LoginResultEnum.USER_DISABLED);
            throw exception(AUTH_LOGIN_USER_DISABLED);
        }

        // 创建 Token 令牌，记录登录日志
        return createTokenAfterLoginSuccess(user.getId(), reqVO.getMobile(), LoginLogTypeEnum.LOGIN_MOBILE);
    }

    private void createLoginLog(Long userId, String username,
                                LoginLogTypeEnum logTypeEnum, LoginResultEnum loginResult) {
        // 插入登录日志
        PlatformLoginLogCreateReqDTO reqDTO = new PlatformLoginLogCreateReqDTO();
        reqDTO.setLogType(logTypeEnum.getType());
        reqDTO.setTraceId(TracerUtils.getTraceId());
        reqDTO.setUserId(userId);
        reqDTO.setUserType(getUserType().getValue());
        reqDTO.setUsername(username);
        reqDTO.setUserAgent(ServletUtils.getUserAgent());
        reqDTO.setUserIp(ServletUtils.getClientIP());
        reqDTO.setResult(loginResult.getResult());
        platformLoginLogService.createLoginLog(reqDTO);
        // 更新最后登录时间
        if (userId != null && Objects.equals(LoginResultEnum.SUCCESS.getResult(), loginResult.getResult())) {
            platformUserService.updateUserLogin(userId, ServletUtils.getClientIP());
        }
    }

    @VisibleForTesting
    void validateCaptcha(AuthLoginReqVO reqVO) {
        // 优先读取 platform_config 动态配置，独立于租户端验证码开关
        Boolean effectiveCaptchaEnable = getPlatformLoginConfig().getCaptchaEnable();
        if (!Boolean.TRUE.equals(effectiveCaptchaEnable)) {
            return;
        }
        // 校验验证码
        ValidationUtils.validate(validator, reqVO, AuthLoginReqVO.CodeEnableGroup.class);
        CaptchaVO captchaVO = new CaptchaVO();
        captchaVO.setCaptchaVerification(reqVO.getCaptchaVerification());
        ResponseModel response = captchaService.verification(captchaVO);
        // 验证不通过
        if (!response.isSuccess()) {
            // 创建登录失败日志（验证码不正确)
            createLoginLog(null, reqVO.getUsername(), LoginLogTypeEnum.LOGIN_USERNAME, LoginResultEnum.CAPTCHA_CODE_ERROR);
            throw exception(AUTH_LOGIN_CAPTCHA_CODE_ERROR, response.getRepMsg());
        }
    }

    private AuthLoginRespVO createTokenAfterLoginSuccess(Long userId, String username, LoginLogTypeEnum logType) {
        // 插入登陆日志
        createLoginLog(userId, username, logType, LoginResultEnum.SUCCESS);
        // 创建访问令牌
        PlatformOAuth2AccessTokenDO accessTokenDO = oauth2TokenServicePlatform.createAccessToken(userId, getUserType().getValue(),
                OAuth2ClientConstants.CLIENT_ID_DEFAULT, null);
        // 构建返回结果
        return BeanUtils.toBean(accessTokenDO, AuthLoginRespVO.class);
    }

    @Override
    public AuthLoginRespVO refreshToken(String refreshToken) {
        PlatformOAuth2AccessTokenDO accessTokenDO = oauth2TokenServicePlatform.refreshAccessToken(refreshToken, OAuth2ClientConstants.CLIENT_ID_DEFAULT);
        return BeanUtils.toBean(accessTokenDO, AuthLoginRespVO.class);
    }

    @Override
    public void logout(String token, Integer logType) {
        // 删除访问令牌
        PlatformOAuth2AccessTokenDO accessTokenDO = oauth2TokenServicePlatform.removeAccessToken(token);
        if (accessTokenDO == null) {
            return;
        }
        // 删除成功，则记录登出日志
        createLogoutLog(accessTokenDO.getUserId(), accessTokenDO.getUserType(), logType);
    }

    private void createLogoutLog(Long userId, Integer userType, Integer logType) {
        PlatformLoginLogCreateReqDTO reqDTO = new PlatformLoginLogCreateReqDTO();
        reqDTO.setLogType(logType);
        reqDTO.setTraceId(TracerUtils.getTraceId());
        reqDTO.setUserId(userId);
        reqDTO.setUserType(userType);
        reqDTO.setUsername(getUsername(userId));
        reqDTO.setUserAgent(ServletUtils.getUserAgent());
        reqDTO.setUserIp(ServletUtils.getClientIP());
        reqDTO.setResult(LoginResultEnum.SUCCESS.getResult());
        platformLoginLogService.createLoginLog(reqDTO);
    }

    private String getUsername(Long userId) {
        if (userId == null) {
            return null;
        }
        PlatformUserDO user = platformUserService.getUser(userId);
        return user != null ? user.getUsername() : null;
    }

    @Override
    public void sendResetPasswordEmailCode(String email) {
        String normalizedEmail = cn.hutool.core.util.StrUtil.trim(email).toLowerCase();
        PlatformUserDO user = platformUserService.getUserByEmail(normalizedEmail);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        Boolean locked = stringRedisTemplate.opsForValue().setIfAbsent(
                RESET_PWD_EMAIL_LOCK_PREFIX + normalizedEmail, "1", 60, java.util.concurrent.TimeUnit.SECONDS);
        if (!Boolean.TRUE.equals(locked)) {
            throw exception(USER_EMAIL_CODE_FREQUENT);
        }
        String code = cn.hutool.core.util.RandomUtil.randomNumbers(6);
        stringRedisTemplate.opsForValue().set(
                RESET_PWD_EMAIL_CODE_PREFIX + normalizedEmail, code, 10, java.util.concurrent.TimeUnit.MINUTES);
        java.util.Map<String, Object> params = new java.util.HashMap<>();
        params.put("code", code);
        params.put("expireMinutes", 10L);
        try {
            mailSendApi.sendSingleMail(normalizedEmail, user.getId(), UserTypeEnum.ADMIN.getValue(),
                    "app-register-code", params);
        } catch (RuntimeException ex) {
            stringRedisTemplate.delete(RESET_PWD_EMAIL_CODE_PREFIX + normalizedEmail);
            stringRedisTemplate.delete(RESET_PWD_EMAIL_LOCK_PREFIX + normalizedEmail);
            throw ex;
        }
    }

    @Override
    public void resetPasswordByEmail(String email, String code, String password) {
        String normalizedEmail = cn.hutool.core.util.StrUtil.trim(email).toLowerCase();
        String key = RESET_PWD_EMAIL_CODE_PREFIX + normalizedEmail;
        String expected = stringRedisTemplate.opsForValue().get(key);
        if (cn.hutool.core.util.StrUtil.isBlank(expected)
                || !cn.hutool.core.util.StrUtil.equals(expected, cn.hutool.core.util.StrUtil.trim(code))) {
            throw exception(USER_EMAIL_CODE_INVALID);
        }
        PlatformUserDO user = platformUserService.getUserByEmail(normalizedEmail);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        stringRedisTemplate.delete(key);
        platformUserService.updateUserPassword(user.getId(), password);
    }

    @Override
    public void resetPasswordByMobile(String mobile, String code, String password) {
        SmsCodeUseReqDTO useReqDTO = new SmsCodeUseReqDTO()
                .setMobile(mobile)
                .setScene(SmsSceneEnum.ADMIN_MEMBER_LOGIN.getScene())
                .setCode(code)
                .setUsedIp(getClientIP());
        smsCodeApi.useSmsCode(useReqDTO);
        PlatformUserDO user = platformUserService.getUserByMobile(mobile);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        platformUserService.updateUserPassword(user.getId(), password);
    }

    private UserTypeEnum getUserType() {
        return UserTypeEnum.PLATFORM;
    }

}
