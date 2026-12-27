package com.shengyu.module.system.service.auth;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.framework.common.util.servlet.ServletUtils.getClientIP;
import static com.shengyu.framework.datapermission.core.util.DataPermissionUtils.getDisableDataPermissionDisable;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;
import static com.shengyu.module.system.enums.ErrorCodeConstants.*;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_EXPIRE;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.ObjectUtil;
import cn.hutool.core.util.StrUtil;
import com.google.common.annotations.VisibleForTesting;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.framework.common.enums.logger.LoginResultEnum;
import com.shengyu.framework.common.enums.oauth2.OAuth2ClientConstants;
import com.shengyu.framework.common.enums.sms.SmsSceneEnum;
import com.shengyu.framework.common.util.date.DateUtils;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.common.util.monitor.TracerUtils;
import org.springframework.data.redis.core.StringRedisTemplate;
import java.time.Duration;
import java.time.LocalDateTime;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.common.util.servlet.ServletUtils;
import com.shengyu.framework.common.util.validation.ValidationUtils;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.framework.datapermission.core.aop.DataPermissionContextHolder;
import com.shengyu.framework.datapermission.core.util.DataPermissionUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.datasource.TenantMasterOnly;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.infra.api.config.ConfigApi;
import com.shengyu.module.platform.api.sms.SmsCodeApi;
import com.shengyu.module.system.controller.admin.auth.vo.TenantLoginConfigRespVO;
import com.shengyu.module.system.service.register.AppEmailVerificationService;
import com.shengyu.module.platform.api.social.TenantSocialUserApi;
import com.shengyu.module.platform.api.social.dto.SocialUserBindReqDTO;
import com.shengyu.module.platform.api.social.dto.SocialUserRespDTO;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.api.logger.dto.LoginLogCreateReqDTO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsSendReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSocialLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToDeptReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToTenantReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.convert.auth.AuthConvert;
import com.shengyu.module.system.dal.dataobject.dept.DeptDO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.shengyu.module.system.dal.mysql.user.AdminUserMapper;
import com.shengyu.module.system.mq.producer.im.ImSessionRevokeProducer;
import com.shengyu.module.system.service.oauth2.OAuth2TokenService;
import com.shengyu.module.system.service.im.ImSyncEpochService;
import com.shengyu.module.system.service.logger.LoginLogService;
import com.shengyu.module.system.service.tenant.TenantService;
import com.shengyu.module.system.service.dept.DeptService;
import com.shengyu.module.system.service.user.AdminUserService;
import com.shengyu.framework.websocket.core.mq.message.ImSessionRevokeMessage;
import com.shengyu.module.system.service.user.SaasUserService;
import com.xingyuv.captcha.model.common.ResponseModel;
import com.xingyuv.captcha.model.vo.CaptchaVO;
import com.xingyuv.captcha.service.CaptchaService;

import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;
import java.util.stream.Collectors;
import jakarta.validation.Validator;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;
import jakarta.servlet.http.HttpServletRequest;

import jakarta.annotation.Resource;

/**
 * Auth Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class AdminAuthServiceImpl implements AdminAuthService {

    @Resource
    private AdminUserService adminUserService;
    @Resource
    private AdminUserMapper userMapper;
    @Resource
    private LoginLogService loginLogService;

    @Resource
    private ImSyncEpochService imSyncEpochService;
    @Resource
    private OAuth2TokenService oauth2TokenService;

    @Resource
    private ImSessionRevokeProducer imSessionRevokeProducer;
    @Resource
    private TenantSocialUserApi socialUserService;
    @Resource
    private Validator validator;
    @Resource
    private CaptchaService captchaService;
    @Resource
    private SmsCodeApi smsCodeApi;

    @Resource
    private SaasUserService saasUserService;

    @Resource
    private TenantService tenantService;

    @Resource
    private DeptService deptService;

    @Resource
    private StringRedisTemplate stringRedisTemplate;

    @Resource
    private ConfigApi configApi;

    @Resource
    private AppEmailVerificationService appEmailVerificationService;

    private static final String TOKEN_DEVICE_REDIS_PREFIX = "auth:token:device:";
    private static final String TENANT_LOGIN_CONFIG_KEY = "tenant.login.config";

    /**
     * 验证码的开关，默认为 true
     */
    @Value("${shengyu.captcha.enable}")
    private Boolean captchaEnable;

    @Override
    public AdminUserDO authenticate(String username, String password) {
        final LoginLogTypeEnum logTypeEnum = LoginLogTypeEnum.LOGIN_USERNAME;
        // 校验账号是否存在
        SaasUserDO saasUserDO = saasUserService.getUserByUsername(username);
        if (saasUserDO == null) {
            throw exception(AUTH_LOGIN_BAD_CREDENTIALS);
        }
        if (!saasUserService.isPasswordMatch(password, saasUserDO.getPassword())) {
            throw exception(AUTH_LOGIN_BAD_CREDENTIALS);
        }
        return getLoginAdminUser(saasUserDO, logTypeEnum);
    }

    @Override
    public AuthLoginRespVO login(AuthLoginReqVO reqVO) {
        // 校验验证码
        validateCaptcha(reqVO);

        // 使用账号密码，进行登录
        AdminUserDO user = authenticate(reqVO.getUsername(), reqVO.getPassword());

        // 如果 socialType 非空，说明需要绑定社交用户
        if (reqVO.getSocialType() != null) {
            SaasUserDO saasUserDO = saasUserService.getUser(user.getSaasUserId());
            //三方平台绑定用户需要操作的是SaaS用户，因为不可能每个租户都要进行重复的绑定
            socialUserService.bindSocialUser(new SocialUserBindReqDTO(saasUserDO.getId(), getUserType().getValue(),
                    reqVO.getSocialType(), reqVO.getSocialCode(), reqVO.getSocialState()));
        }
        // 创建 Token 令牌需要基于租户用户，因为每个租户的登录逻辑是跟随租户进行的，记录登录日志
        return createTokenAfterLoginSuccess(user, reqVO.getUsername(), LoginLogTypeEnum.LOGIN_USERNAME);
    }

    @Override
    public AuthLoginRespVO appLogin(AuthLoginReqVO reqVO) {
        // App 端账号密码登录不使用 Web 管理端图形验证码。
        AdminUserDO user = authenticate(reqVO.getUsername(), reqVO.getPassword());
        return createTokenAfterLoginSuccess(user, reqVO.getUsername(), LoginLogTypeEnum.LOGIN_USERNAME);
    }

    @Override
    public AuthLoginRespVO loginBySaasUserId(Long saasUserId, Long targetTenantId, LoginLogTypeEnum logType) {
        SaasUserDO saasUserDO = saasUserService.getUser(saasUserId);
        if (saasUserDO == null) {
            throw exception(USER_NOT_EXISTS);
        }
        AdminUserDO adminUser;
        if (targetTenantId != null) {
            TenantRespDTO tenantRespDTO = Optional.ofNullable(tenantService.getTenantById(targetTenantId))
                    .orElseThrow(() -> exception(TENANT_NOT_EXISTS));
            if (CommonStatusEnum.DISABLE.getStatus().equals(tenantRespDTO.getStatus())) {
                throw exception(TENANT_DISABLE, tenantRespDTO.getName());
            }
            if (DateUtils.isExpired(tenantRespDTO.getExpireTime())) {
                throw exception(TENANT_EXPIRE, tenantRespDTO.getName());
            }
            adminUser = getToTenantAdminUser(saasUserDO, targetTenantId, null);
            if (adminUser == null) {
                throw exception(AUTH_TO_TENANT_EXCEPTION);
            }
        } else {
            adminUser = getLoginAdminUser(saasUserDO, logType);
        }
        return createTokenAfterLoginSuccess(adminUser, saasUserDO.getUsername(), logType);
    }

    @Override
    public void sendSmsCode(AuthSmsSendReqVO reqVO) {
        // 登录场景，验证是否存在
        if (saasUserService.getUserByMobile(reqVO.getMobile()) == null) {
            throw exception(AUTH_MOBILE_NOT_EXISTS);
        }
        // 发送验证码
        smsCodeApi.sendSmsCode(AuthConvert.INSTANCE.convert(reqVO).setCreateIp(getClientIP()));
    }

    @Override
    public AuthLoginRespVO smsLogin(AuthSmsLoginReqVO reqVO) {
        // 校验验证码
        smsCodeApi.useSmsCode(AuthConvert.INSTANCE.convert(reqVO, SmsSceneEnum.ADMIN_MEMBER_LOGIN.getScene(), getClientIP()));

        // 获得用户信息
        SaasUserDO saasUserDO = saasUserService.getUserByMobile(reqVO.getMobile());
        if (saasUserDO == null) {
            throw exception(USER_NOT_EXISTS);
        }
        AdminUserDO adminUser = getLoginAdminUser(saasUserDO, null);
        // 创建 Token 令牌，记录登录日志
        return createTokenAfterLoginSuccess(adminUser, reqVO.getMobile(), LoginLogTypeEnum.LOGIN_MOBILE);
    }

    @Override
    public void resetPassword(String mobile, String code, String password) {
        // 校验短信验证码
        AuthSmsLoginReqVO smsReqVO = new AuthSmsLoginReqVO();
        smsReqVO.setMobile(mobile);
        smsReqVO.setCode(code);
        smsCodeApi.useSmsCode(AuthConvert.INSTANCE.convert(smsReqVO, SmsSceneEnum.ADMIN_MEMBER_LOGIN.getScene(), getClientIP()));

        SaasUserDO saasUserDO = saasUserService.getUserByMobile(mobile);
        if (saasUserDO == null) {
            throw exception(USER_NOT_EXISTS);
        }
        saasUserService.updateUserPassword(saasUserDO.getId(), password);
    }

    @Override
    public void sendResetEmailCode(String email) {
        String normalizedEmail = StrUtil.trim(email).toLowerCase();
        if (saasUserService.getUserByUsername(normalizedEmail) == null) {
            throw exception(USER_NOT_EXISTS);
        }
        appEmailVerificationService.sendCode(normalizedEmail, AppEmailVerificationService.SCENE_RESET_PASSWORD);
    }

    @Override
    public void resetPasswordByEmail(String email, String code, String password) {
        String normalizedEmail = StrUtil.trim(email).toLowerCase();
        appEmailVerificationService.verifyCode(normalizedEmail, code, AppEmailVerificationService.SCENE_RESET_PASSWORD);
        SaasUserDO saasUserDO = saasUserService.getUserByUsername(normalizedEmail);
        if (saasUserDO == null) {
            throw exception(USER_NOT_EXISTS);
        }
        saasUserService.updateUserPassword(saasUserDO.getId(), password);
    }

    @Override
    public TenantLoginConfigRespVO getTenantLoginConfig() {
        return getTenantLoginConfig(null, null);
    }

    @Override
    public TenantLoginConfigRespVO getTenantLoginConfig(Long tenantId, String website) {
        TenantLoginConfigRespVO base = parseGlobalTenantLoginConfig();
        Long resolvedTenantId = tenantId != null ? tenantId : TenantContextHolder.getTenantId();
        TenantRespDTO tenant = null;
        if (resolvedTenantId != null) {
            tenant = tenantService.getTenantById(resolvedTenantId);
        } else if (StrUtil.isNotBlank(website)) {
            tenant = tenantService.getTenantByWebsite(website);
        }
        if (tenant != null && StrUtil.isNotBlank(tenant.getLoginConfig())) {
            TenantLoginConfigRespVO custom = JsonUtils.parseObject(tenant.getLoginConfig(), TenantLoginConfigRespVO.class);
            if (custom != null && Boolean.TRUE.equals(custom.getOverrideGlobal())) {
                if (custom.getCaptchaEnable() == null) {
                    custom.setCaptchaEnable(base.getCaptchaEnable());
                }
                custom.setTenantId(tenant.getId());
                custom.setTenantName(tenant.getName());
                return custom;
            }
        }
        if (tenant != null) {
            base.setTenantId(tenant.getId());
            base.setTenantName(tenant.getName());
        }
        return base;
    }

    private TenantLoginConfigRespVO parseGlobalTenantLoginConfig() {
        String raw = configApi.getConfigValueByKey(TENANT_LOGIN_CONFIG_KEY);
        TenantLoginConfigRespVO parsed = StrUtil.isNotBlank(raw)
                ? JsonUtils.parseObject(raw, TenantLoginConfigRespVO.class)
                : null;
        if (parsed == null) {
            parsed = new TenantLoginConfigRespVO();
        }
        if (parsed.getCaptchaEnable() == null) {
            parsed.setCaptchaEnable(Boolean.TRUE.equals(captchaEnable));
        }
        return parsed;
    }

    private void createLoginLog(Long userId, String username,
                                LoginLogTypeEnum logTypeEnum, LoginResultEnum loginResult) {
        // 插入登录日志
        LoginLogCreateReqDTO reqDTO = new LoginLogCreateReqDTO();
        reqDTO.setLogType(logTypeEnum.getType());
        reqDTO.setTraceId(TracerUtils.getTraceId());
        reqDTO.setUserId(userId);
        reqDTO.setUserType(getUserType().getValue());
        reqDTO.setUsername(username);
        reqDTO.setUserAgent(ServletUtils.getUserAgent());
        reqDTO.setUserIp(getClientIP());
        reqDTO.setResult(loginResult.getResult());
        loginLogService.createLoginLog(reqDTO);
        // 更新最后登录时间
        if (userId != null && Objects.equals(LoginResultEnum.SUCCESS.getResult(), loginResult.getResult())) {
            adminUserService.updateUserLogin(userId, getClientIP());
        }
    }

    @Override
    public AuthLoginRespVO socialLogin(AuthSocialLoginReqVO reqVO) {
        // 使用 code 授权码，进行登录。然后，获得到绑定的用户编号
        SocialUserRespDTO socialUser = socialUserService.getSocialUserByCode(UserTypeEnum.ADMIN.getValue(), reqVO.getType(),
                reqVO.getCode(), reqVO.getState());
        if (socialUser == null || socialUser.getSaasUserId() == null) {
            throw exception(AUTH_THIRD_LOGIN_NOT_BIND);
        }

        // 获得用户
        SaasUserDO saasUserDO = saasUserService.getUser(socialUser.getSaasUserId());
        if (saasUserDO == null) {
            throw exception(USER_NOT_EXISTS);
        }
        AdminUserDO adminUser = getLoginAdminUser(saasUserDO, null);
        // 创建 Token 令牌，记录登录日志
        return createTokenAfterLoginSuccess(adminUser, saasUserDO.getUsername(), LoginLogTypeEnum.LOGIN_SOCIAL);
    }

    @VisibleForTesting
    void validateCaptcha(AuthLoginReqVO reqVO) {
        // 按当前租户（或全局租户默认配置）决定是否校验验证码，彻底与平台端隔离
        Boolean effectiveCaptchaEnable = getTenantLoginConfig(TenantContextHolder.getTenantId(), null).getCaptchaEnable();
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

    private AuthLoginRespVO createTokenAfterLoginSuccess(AdminUserDO user, String username, LoginLogTypeEnum logType) {
        if (user.getTenantId() != null) {
            return TenantUtils.execute(user.getTenantId(), () -> doCreateTokenAfterLoginSuccess(user, username, logType));
        }
        return doCreateTokenAfterLoginSuccess(user, username, logType);
    }

    private AuthLoginRespVO doCreateTokenAfterLoginSuccess(AdminUserDO user, String username, LoginLogTypeEnum logType) {
        // 插入登陆日志（自动落入当前租户独立库/共享库）
        createLoginLog(user.getId(), username, logType, LoginResultEnum.SUCCESS);
        // 创建访问令牌（OAuth2TokenServiceImpl 已标记 @MasterDS，强制落入平台控制面 master）
        OAuth2AccessTokenDO accessTokenDO = oauth2TokenService.createAccessToken(user.getId(), getUserType().getValue(),
                resolveOAuth2ClientIdForCurrentRequest(), null);
        cacheTokenDeviceMetadata(accessTokenDO);
        // 构建返回结果
        AuthLoginRespVO loginRespVO = BeanUtils.toBean(accessTokenDO, AuthLoginRespVO.class);
        loginRespVO.setDeptId(user.getDeptId());
        // 填充租户名称
        TenantRespDTO tenant = tenantService.getTenantById(user.getTenantId());
        if (tenant != null) {
            loginRespVO.setTenantName(tenant.getName());
        }
        return loginRespVO;
    }

    @Override
    public AuthLoginRespVO refreshToken(String refreshToken) {
        OAuth2AccessTokenDO accessTokenDO = oauth2TokenService.refreshAccessToken(refreshToken, resolveOAuth2ClientIdForCurrentRequest());
        cacheTokenDeviceMetadata(accessTokenDO);
        AuthLoginRespVO respVO = BeanUtils.toBean(accessTokenDO, AuthLoginRespVO.class);
        if (accessTokenDO != null && accessTokenDO.getUserId() != null) {
            AdminUserDO user = userMapper.selectById(accessTokenDO.getUserId());
            if (user != null) {
                respVO.setDeptId(user.getDeptId());
            }
        }
        return respVO;
    }

    private String resolveOAuth2ClientIdForCurrentRequest() {
        try {
            ServletRequestAttributes attrs = (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
            if (attrs == null) {
                return OAuth2ClientConstants.CLIENT_ID_TENANT;
            }
            HttpServletRequest request = attrs.getRequest();
            if (request == null) {
                return OAuth2ClientConstants.CLIENT_ID_TENANT;
            }
            String uri = request.getRequestURI();
            if (StrUtil.isNotBlank(uri) && StrUtil.containsIgnoreCase(uri, "/app-api/")) {
                return OAuth2ClientConstants.CLIENT_ID_TENANT_IM_UNIAPPX;
            }
        } catch (Exception ignore) {
            // ignore
        }
        return OAuth2ClientConstants.CLIENT_ID_TENANT;
    }

    @Override
    public AuthLoginRespVO toTenant(ToTenantReqVO reqVO, String token) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据
        DataPermission dataPermission = getDisableDataPermissionDisable();
        DataPermissionContextHolder.add(dataPermission);
        try {
            Long targetTenantId = Long.parseLong(reqVO.getId());
            TenantRespDTO tenantRespDTO = Optional.ofNullable(tenantService.getTenantById(targetTenantId))
                .orElseThrow(() -> exception(TENANT_NOT_EXISTS));
            if (tenantRespDTO.getStatus().equals(CommonStatusEnum.DISABLE.getStatus())) {
                throw exception(TENANT_DISABLE, tenantRespDTO.getName());
            }
            if (DateUtils.isExpired(tenantRespDTO.getExpireTime())) {
                throw exception(TENANT_EXPIRE, tenantRespDTO.getName());
            }
            UserRespVO userRespVO = Optional.ofNullable(adminUserService.getUser(getLoginUserId()))
                .orElseThrow(() -> exception(AUTH_TOKEN_EXPIRED));
            SaasUserDO saasUserDO = saasUserService.getUser(userRespVO.getSaasUserId());
            //切换的目标租户是否用户合规
            AdminUserDO adminUser = getToTenantAdminUser(saasUserDO, tenantRespDTO.getId(), null);
            if (adminUser == null) {
                throw exception(AUTH_TO_TENANT_EXCEPTION);
            }
            //清除原來的登录token
            if (StrUtil.isNotBlank(token)) {
                logout(token, LoginLogTypeEnum.LOGOUT_TO_TENANT.getType());
            }
            //更新SaaS用户信息（内部按目标租户切换数据源激活待审核成员，并更新 master 的 defaultTenant）
            setSaasUserInfo(saasUserDO, adminUser);
            Long oldTenantId = TenantContextHolder.getTenantId();
            Long oldUserId = userRespVO.getId();
            // 创建 Token 令牌与登录日志必须在目标租户数据源上下文中执行，避免写入原租户库
            AuthLoginRespVO loginRespVO = TenantUtils.execute(adminUser.getTenantId(), () ->
                    createTokenAfterLoginSuccess(adminUser, saasUserDO.getUsername(), LoginLogTypeEnum.LOGIN_USERNAME));
            // 通知该用户旧租户下的在线端清空本地 IM 缓存（支持多端同步企业切换）
            try {
                imSyncEpochService.broadcastResetToUser(oldTenantId, oldUserId, "TENANT_SWITCH");
            } catch (Exception e) {
                log.warn("[toTenant] 下发企业切换强清指令失败: oldTenantId={}, oldUserId={}, error={}",
                        oldTenantId, oldUserId, e.getMessage());
            }
            return loginRespVO;
        } finally {
            DataPermissionContextHolder.remove();
        }
    }

    @Override
    @TenantMasterOnly // 切换部门强一致走租户主库，避免主从复制延迟导致立即刷新权限读到旧部门
    public ToDeptReqVO toDept(ToDeptReqVO reqVO) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据
        DataPermission dataPermission = getDisableDataPermissionDisable();
        DataPermissionContextHolder.add(dataPermission);
        try {
            Long loginUserId = getLoginUserId();
            if (reqVO.getId() == null) {
                // 取消定位具体部门，恢复默认全量归属部门数据权限视角
                adminUserService.updateUserDeptId(loginUserId, null);
                return reqVO;
            }
            DeptDO deptDO = Optional.ofNullable(deptService.getDept(reqVO.getId()))
              .orElseThrow(() -> exception(DEPT_NOT_FOUND));
            // 切换的目标部门是否合规
            if (!CommonStatusEnum.ENABLE.getStatus().equals(deptDO.getStatus())) {
                throw exception(DEPT_NOT_ENABLE, deptDO.getName());
            }
            // 非租户管理员仅允许切换到自己归属的部门，防止越权修改定位部门绕过数据权限
            if (!adminUserService.hasTenantAdmin(loginUserId)) {
                java.util.Set<Long> myDeptIds = adminUserService.getUserDeptIds(loginUserId);
                if (!myDeptIds.contains(reqVO.getId())) {
                    throw new com.shengyu.framework.common.exception.ServiceException(403, "无权切换到未分配的部门");
                }
            }
            adminUserService.updateUserDeptId(loginUserId, reqVO.getId());
            return reqVO;
        } finally {
            DataPermissionContextHolder.remove();
        }
    }

    @Override
    public void logout(String token, Integer logType) {
        // 删除访问令牌
        OAuth2AccessTokenDO accessTokenDO = oauth2TokenService.removeAccessToken(token);
        if (accessTokenDO == null) {
            return;
        }
        // 删除成功，则记录登出日志（恢复令牌所属租户上下文与数据源，避免免 tenant-id 登出时报错）
        if (accessTokenDO.getTenantId() != null) {
            TenantUtils.execute(accessTokenDO.getTenantId(), () ->
                    createLogoutLog(accessTokenDO.getUserId(), accessTokenDO.getUserType(), logType));
        } else {
            createLogoutLog(accessTokenDO.getUserId(), accessTokenDO.getUserType(), logType);
        }

        // 通知 IM 网关撤销会话，携带精确的 deviceType/deviceId 维度
        ImSessionRevokeMessage revokeMessage = new ImSessionRevokeMessage()
            .setUserId(accessTokenDO.getUserId())
            .setUserType(accessTokenDO.getUserType())
            .setTenantId(accessTokenDO.getTenantId())
            .setClientId(accessTokenDO.getClientId())
            .setAccessToken(token)
            .setAction("LOGOUT")
            .setReason("用户登出");
        TokenDeviceMetadata deviceMeta = consumeTokenDeviceMetadata(token);
        if (deviceMeta != null) {
            revokeMessage.setDeviceType(deviceMeta.getDeviceType());
            revokeMessage.setDeviceId(deviceMeta.getDeviceId());
        }
        imSessionRevokeProducer.send(revokeMessage);
    }

    private void cacheTokenDeviceMetadata(OAuth2AccessTokenDO accessTokenDO) {
        try {
            ServletRequestAttributes attrs = (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
            if (attrs == null || attrs.getRequest() == null || accessTokenDO == null) {
                return;
            }
            HttpServletRequest request = attrs.getRequest();
            String deviceId = request.getHeader("device-id");
            String deviceTypeRaw = request.getHeader("device-type");
            Integer deviceType = StrUtil.isNumeric(deviceTypeRaw) ? Integer.valueOf(deviceTypeRaw) : null;
            if (StrUtil.isBlank(deviceId) && deviceType == null) {
                return;
            }
            TokenDeviceMetadata meta = new TokenDeviceMetadata();
            meta.setDeviceId(deviceId);
            meta.setDeviceType(deviceType);
            long ttlSeconds = 1800L;
            if (accessTokenDO.getExpiresTime() != null) {
                long diff = Duration.between(LocalDateTime.now(), accessTokenDO.getExpiresTime()).getSeconds();
                if (diff > 0) {
                    ttlSeconds = diff;
                }
            }
            stringRedisTemplate.opsForValue().set(
                    TOKEN_DEVICE_REDIS_PREFIX + accessTokenDO.getAccessToken(),
                    JsonUtils.toJsonString(meta),
                    Duration.ofSeconds(ttlSeconds));
        } catch (Exception ignore) {
            // 设备元数据缓存失败不影响主登录流程
        }
    }

    private TokenDeviceMetadata consumeTokenDeviceMetadata(String token) {
        try {
            String key = TOKEN_DEVICE_REDIS_PREFIX + token;
            String json = stringRedisTemplate.opsForValue().get(key);
            if (StrUtil.isBlank(json)) {
                return null;
            }
            stringRedisTemplate.delete(key);
            return JsonUtils.parseObject(json, TokenDeviceMetadata.class);
        } catch (Exception ignore) {
            return null;
        }
    }

    @lombok.Data
    private static class TokenDeviceMetadata {
        private Integer deviceType;
        private String deviceId;
    }

    private void createLogoutLog(Long userId, Integer userType, Integer logType) {
        LoginLogCreateReqDTO reqDTO = new LoginLogCreateReqDTO();
        reqDTO.setLogType(logType);
        reqDTO.setTraceId(TracerUtils.getTraceId());
        reqDTO.setUserId(userId);
        reqDTO.setUserType(userType);
        if (ObjectUtil.equal(getUserType().getValue(), userType)) {
            reqDTO.setUsername(getUsername(userId));
        }
        reqDTO.setUserAgent(ServletUtils.getUserAgent());
        reqDTO.setUserIp(getClientIP());
        reqDTO.setResult(LoginResultEnum.SUCCESS.getResult());
        loginLogService.createLoginLog(reqDTO);
    }

    private String getUsername(Long userId) {
        if (userId == null) {
            return null;
        }
        UserRespVO user = adminUserService.getUser(userId);
        if (user == null || user.getSaasUserId() == null) {
            return null;
        }
        SaasUserDO saasUserDO = saasUserService.getUser(user.getSaasUserId());
        return saasUserDO != null ? saasUserDO.getUsername() : null;
    }

    private UserTypeEnum getUserType() {
        return UserTypeEnum.ADMIN;
    }

    /**
     * 获取租户用户信息，并更新SaaS用户信息
     * @param saasUserDO saas用户
     * @return 对应租户用户
     */
    private AdminUserDO getLoginAdminUser(SaasUserDO saasUserDO, LoginLogTypeEnum logTypeEnum) {
        //查询当前用户默认的租户id
        AdminUserDO adminUser = getLoginAdminUser(saasUserDO, saasUserDO.getDefaultTenant(), logTypeEnum);
        //如果默认的禁用了，则只能取它自己的所属租户了
        if (Objects.isNull(adminUser)) {
            throw exception(AUTH_LOGIN_EXCEPTION);
        }
        //更新SaaS用户信息
        setSaasUserInfo(saasUserDO, adminUser);
        return adminUser;
    }

    /**
     * de登录时根据SaaS用户查询可用租户的可用用户信息
     * @param saasUserDO SaaS用户
     * @param tenantId 默认租户id
     * @param logTypeEnum 登录类型
     * @return 对应租户的用户信息
     */
    private AdminUserDO getLoginAdminUser(SaasUserDO saasUserDO, Long tenantId, LoginLogTypeEnum logTypeEnum) {
        // 1. 优先直接按默认租户路由查询（兼容独立库/远端库租户，避免仅扫描 master 找不到独立库成员）
        if (tenantId != null) {
            TenantRespDTO defaultTenant = tenantService.getTenantById(tenantId);
            if (defaultTenant != null && CommonStatusEnum.ENABLE.getStatus().equals(defaultTenant.getStatus())) {
                AtomicReference<AdminUserDO> directUserRef = new AtomicReference<>(null);
                TenantUtils.execute(tenantId, () ->
                        DataPermissionUtils.executeIgnore(() ->
                                directUserRef.set(userMapper.selectByTenantIdAndSaasUserId(tenantId, saasUserDO.getId()))));
                AdminUserDO directUser = directUserRef.get();
                if (directUser != null
                        && (CommonStatusEnum.ENABLE.getStatus().equals(directUser.getStatus())
                        || CommonStatusEnum.AWAIT.getStatus().equals(directUser.getStatus()))) {
                    return directUser;
                }
            }
        }

        // 2. 默认租户不可用或未命中时，回退扫描共享池 master 中归属该 SaaS 用户的可用租户成员
        AtomicReference<AdminUserDO> adminUserDO = new AtomicReference<>(null);
        //忽略多租户进行查询
        TenantUtils.executeIgnore(() -> {
            // 关闭数据权限，避免因为没有数据权限，查询不到数据
            DataPermissionUtils.executeIgnore(() -> {
                //对应租户所有用户
                List<AdminUserDO> userDOList = userMapper.selectList(AdminUserDO::getSaasUserId, saasUserDO.getId());
                if (CollUtil.isEmpty(userDOList)) {
                    return;
                }
                List<Long> tenantIdList = userDOList.stream().map(AdminUserDO::getTenantId).collect(Collectors.toList());
                //对应所有租户
                List<TenantRespDTO> respDTOList = tenantService.getTenantList(tenantIdList);
                //租户条件满足，对应租户内部的用户也满足
                TenantRespDTO tenantRespDTO = respDTOList.stream().filter(tenant -> tenant.getId().equals(tenantId)).findFirst().orElse(null);
                if (Objects.nonNull(tenantRespDTO) && tenantRespDTO.getStatus().equals(CommonStatusEnum.ENABLE.getStatus())) {
                    userDOList.stream().filter(userDO -> userDO.getTenantId().equals(tenantId)
                            &&
                            //启用或者待审核用户
                            (userDO.getStatus().equals(CommonStatusEnum.ENABLE.getStatus()) || userDO.getStatus().equals(CommonStatusEnum.AWAIT.getStatus()))
                    ).findFirst().ifPresent(adminUserDO::set);
                }
                if (Objects.nonNull(adminUserDO.get())) {
                    return;
                }
                //排除掉禁用的租户和上面已经不满足的租户
                respDTOList = respDTOList.stream()
                        .filter(tenant -> tenant.getStatus().equals(CommonStatusEnum.ENABLE.getStatus()) && !tenant.getId().equals(tenantId))
                        .collect(Collectors.toList());
                for (TenantRespDTO tenant : respDTOList) {
                    userDOList.stream().filter(userDO -> userDO.getTenantId().equals(tenant.getId())
                            &&
                            //启用或者待审核用户
                            (userDO.getStatus().equals(CommonStatusEnum.ENABLE.getStatus()) || userDO.getStatus().equals(CommonStatusEnum.AWAIT.getStatus()))
                    ).findFirst().ifPresent(adminUserDO::set);
                    if (Objects.nonNull(adminUserDO.get())) {
                        return;
                    }
                }
            });
        });
        return adminUserDO.get();
    }

    /**
     * 根据SaaS用户查询对应租户的用户信息
     * @param saasUserDO SaaS用户
     * @param tenantId 租户id
     * @param logTypeEnum 登录类型
     * @return 对应租户的用户信息
     */
    private AdminUserDO getToTenantAdminUser(SaasUserDO saasUserDO, Long tenantId, LoginLogTypeEnum logTypeEnum) {
        // 必须通过 TenantUtils.execute 同步切换租户上下文与动态数据源（兼容跨独立库/远端库切换企业）
        return TenantUtils.execute(tenantId, () -> {
            AdminUserDO adminUserDO = adminUserService.getUserBySaasUserId(saasUserDO.getId());
            // 检查是否被删除
            if (Objects.isNull(adminUserDO)) {
                return null;
            }
            // 是否禁用
            if (CommonStatusEnum.isDisable(adminUserDO.getStatus())) {
                if (Objects.nonNull(logTypeEnum)) {
                    createLoginLog(adminUserDO.getId(), saasUserDO.getUsername(), logTypeEnum, LoginResultEnum.USER_DISABLED);
                }
                return null;
            }
            return adminUserDO;
        });
    }

    /**
     * 更新SaaS用户信息
     * @param saasUserDO SaaS用户
     * @param adminUser SaaS用户对应租户的用户信息
     */
    private void setSaasUserInfo(SaasUserDO saasUserDO, AdminUserDO adminUser) {
        //设置登录的租户id
        if (Objects.isNull(adminUser)) {
            throw exception(AUTH_TENANT_EXCEPTION);
        }
        //如果是对方邀请的该用户，然后该用户又主动点击进入租户，则被视为主动同意，在目标租户数据源下激活成员状态
        if (CommonStatusEnum.AWAIT.getStatus().equals(adminUser.getStatus())) {
            TenantUtils.execute(adminUser.getTenantId(), () ->
                    adminUserService.updateUserStatus(adminUser.getId(), CommonStatusEnum.ENABLE.getStatus()));
        }
        //设置SaaS用户默认租户（system_saas_user 为全局表，强制走 master 控制面）
        saasUserService.updateUserDefaultTenant(saasUserDO.getId(), adminUser.getTenantId());
    }

}
