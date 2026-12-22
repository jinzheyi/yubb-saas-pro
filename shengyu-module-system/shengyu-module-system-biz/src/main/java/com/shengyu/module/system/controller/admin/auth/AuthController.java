package com.shengyu.module.system.controller.admin.auth;

import static com.shengyu.framework.common.pojo.CommonResult.success;
import static com.shengyu.framework.common.util.collection.CollectionUtils.convertSet;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.operatelog.core.annotations.OperateLog;
import com.shengyu.framework.security.config.SecurityProperties;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.platform.api.social.TenantSocialClientApi;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuListReqDTO;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuRespDTO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthPermissionInfoRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsSendReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSocialLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToDeptReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToTenantReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.convert.auth.AuthConvert;
import com.shengyu.module.system.dal.dataobject.permission.RoleDO;
import com.shengyu.module.system.service.auth.AdminAuthService;
import com.shengyu.module.system.service.permission.MenuService;
import com.shengyu.module.system.service.permission.PermissionService;
import com.shengyu.module.system.service.permission.RoleService;
import com.shengyu.module.system.service.user.AdminUserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.Parameters;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import javax.annotation.Resource;
import javax.annotation.security.PermitAll;
import javax.servlet.http.HttpServletRequest;
import javax.validation.Valid;
import lombok.extern.slf4j.Slf4j;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "管理后台 - 认证")
@RestController
@RequestMapping("/system/auth")
@Validated
@Slf4j
public class AuthController {

    @Resource
    private AdminAuthService adminAuthService;
    @Resource
    private AdminUserService adminUserService;
    @Resource
    private RoleService roleService;
    @Resource
    private PermissionService permissionService;
    @Resource
    private SecurityProperties securityProperties;

    @Resource
    private TenantSocialClientApi socialClientApi;

    @Resource
    private MenuService menuService;

    @PostMapping("/login")
    @PermitAll
    @Operation(summary = "使用账号密码登录")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> login(@RequestBody @Valid AuthLoginReqVO reqVO) {
        return success(adminAuthService.login(reqVO));
    }

    @PostMapping("/logout")
    @PermitAll
    @Operation(summary = "登出系统")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<Boolean> logout(HttpServletRequest request) {
        String token = SecurityFrameworkUtils.obtainAuthorization(request,
                securityProperties.getTokenHeader(), securityProperties.getTokenParameter());
        if (StrUtil.isNotBlank(token)) {
            adminAuthService.logout(token, LoginLogTypeEnum.LOGOUT_SELF.getType());
        }
        return success(true);
    }

    @PostMapping("/refresh-token")
    @PermitAll
    @Operation(summary = "刷新令牌")
    @Parameter(name = "refreshToken", description = "刷新令牌", required = true)
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> refreshToken(@RequestParam("refreshToken") String refreshToken) {
        return success(adminAuthService.refreshToken(refreshToken));
    }

    @GetMapping("/get-permission-info")
    @Operation(summary = "获取登录用户的权限信息")
    public CommonResult<AuthPermissionInfoRespVO> getPermissionInfo() {
        // 1.1 获得用户信息
        UserRespVO user = adminUserService.getUser(getLoginUserId());
        if (user == null) {
            return null;
        }
        List<RoleDO> roles = Collections.emptyList();
        Set<Long> menuIds;
        if (adminUserService.hasTenantAdmin(user.getId())) {
            menuIds = permissionService.getRoleMenuListByTenantPackageAndPlugMenu();
        } else {
            // 1.2 获得角色列表
            Set<Long> roleIds = permissionService.getUserRoleIdListByUserId(getLoginUserId());
            if (CollUtil.isEmpty(roleIds)) {
                return success(AuthConvert.INSTANCE.convert(user, Collections.emptyList(), Collections.emptyList()));
            }
            roles = roleService.getRoleList(roleIds);
            // 移除禁用的角色
            roles.removeIf(role -> !CommonStatusEnum.ENABLE.getStatus().equals(role.getStatus()));
            // 1.3 获得菜单列表
            menuIds = permissionService.getRoleMenuListByRoleId(convertSet(roles, RoleDO::getId));
        }
        TenantMenuListReqDTO reqDTO = new TenantMenuListReqDTO();
        reqDTO.setStatus(CommonStatusEnum.ENABLE.getStatus());
        reqDTO.setIds(new ArrayList<>(menuIds));
        List<TenantMenuRespDTO> menuList = menuService.getMenuListSimpleByTenant(reqDTO);
        // 2. 拼接结果返回
        return success(AuthConvert.INSTANCE.convert(user, roles, menuList));
    }

    // ========== 短信登录相关 ==========

    @PostMapping("/sms-login")
    @PermitAll
    @Operation(summary = "使用短信验证码登录")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> smsLogin(@RequestBody @Valid AuthSmsLoginReqVO reqVO) {
        return success(adminAuthService.smsLogin(reqVO));
    }

    @PostMapping("/send-sms-code")
    @PermitAll
    @Operation(summary = "发送手机验证码")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<Boolean> sendLoginSmsCode(@RequestBody @Valid AuthSmsSendReqVO reqVO) {
        adminAuthService.sendSmsCode(reqVO);
        return success(true);
    }

    @GetMapping("/login-config")
    @PermitAll
    @com.shengyu.framework.tenant.core.aop.TenantIgnore
    @Operation(summary = "获取租户登录方式与风格动态配置")
    public CommonResult<com.shengyu.module.system.controller.admin.auth.vo.TenantLoginConfigRespVO> getLoginConfig(
            @RequestParam(value = "tenantId", required = false) Long tenantId,
            @RequestParam(value = "website", required = false) String website) {
        return success(adminAuthService.getTenantLoginConfig(tenantId, website));
    }

    @PostMapping("/send-reset-email-code")
    @PermitAll
    @com.shengyu.framework.tenant.core.aop.TenantIgnore
    @Operation(summary = "发送忘记密码邮箱验证码")
    @OperateLog(enable = false)
    public CommonResult<Boolean> sendResetEmailCode(@RequestBody @Valid AuthResetEmailSendReqVO reqVO) {
        adminAuthService.sendResetEmailCode(reqVO.getEmail());
        return success(true);
    }

    @PostMapping("/reset-password")
    @PermitAll
    @com.shengyu.framework.tenant.core.aop.TenantIgnore
    @Operation(summary = "忘记密码重置（支持邮箱验证码或手机短信验证码）")
    @OperateLog(enable = false)
    public CommonResult<Boolean> resetPassword(@RequestBody @Valid AuthResetPasswordReqVO reqVO) {
        if (StrUtil.isNotBlank(reqVO.getEmail())) {
            adminAuthService.resetPasswordByEmail(reqVO.getEmail(), reqVO.getCode(), reqVO.getPassword());
        } else if (StrUtil.isNotBlank(reqVO.getMobile())) {
            adminAuthService.resetPassword(reqVO.getMobile(), reqVO.getCode(), reqVO.getPassword());
        } else {
            throw com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0(
                    com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "邮箱或手机号不能为空");
        }
        return success(true);
    }

    @lombok.Data
    public static class AuthResetEmailSendReqVO {
        @javax.validation.constraints.NotEmpty(message = "邮箱不能为空")
        @javax.validation.constraints.Email(message = "邮箱格式不正确")
        private String email;
    }

    @lombok.Data
    public static class AuthResetPasswordReqVO {
        @javax.validation.constraints.Email(message = "邮箱格式不正确")
        private String email;
        private String mobile;
        @javax.validation.constraints.NotEmpty(message = "验证码不能为空")
        private String code;
        @javax.validation.constraints.NotEmpty(message = "新密码不能为空")
        @org.hibernate.validator.constraints.Length(min = 4, max = 32, message = "密码长度需在 4-32 位之间")
        private String password;
    }

    // ========== 社交登录相关 ==========

    @GetMapping("/social-auth-redirect")
    @PermitAll
    @Operation(summary = "社交授权的跳转")
    @Parameters({
            @Parameter(name = "type", description = "社交类型", required = true),
            @Parameter(name = "redirectUri", description = "回调路径")
    })
    public CommonResult<String> socialLogin(@RequestParam("type") Integer type,
                                            @RequestParam("redirectUri") String redirectUri) {
        return success(socialClientApi.getAuthorizeUrl(
                type, UserTypeEnum.ADMIN.getValue(), redirectUri));
    }

    @PostMapping("/social-login")
    @PermitAll
    @Operation(summary = "社交快捷登录，使用 code 授权码", description = "适合未登录的用户，但是社交账号已绑定用户")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> socialQuickLogin(@RequestBody @Valid AuthSocialLoginReqVO reqVO) {
        return success(adminAuthService.socialLogin(reqVO));
    }

    @PostMapping("/toTenant")
    @Operation(summary = "跳转到目标租户", description = "跳转到目标租户")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> toTenant(@RequestBody @Valid ToTenantReqVO reqVO, HttpServletRequest request) {
        String token = SecurityFrameworkUtils.obtainAuthorization(request,
            securityProperties.getTokenHeader(), securityProperties.getTokenParameter());
        return success(adminAuthService.toTenant(reqVO, token));
    }

    @PostMapping("/toDept")
    @Operation(summary = "跳转到目标部门", description = "跳转到目标部门")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<ToDeptReqVO> toDept(@RequestBody @Valid ToDeptReqVO reqVO) {
        return success(adminAuthService.toDept(reqVO));
    }

}
