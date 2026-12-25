package com.shengyu.module.platform.controller.platform.auth;

import static com.shengyu.framework.common.pojo.CommonResult.success;
import static com.shengyu.framework.common.util.collection.CollectionUtils.convertSet;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getPlatformLoginUserId;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.obtainAuthorization;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.framework.common.enums.permission.MenuTypeEnum;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.operatelog.core.annotations.OperateLog;
import com.shengyu.framework.security.config.SecurityProperties;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthLoginReqVO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthLoginRespVO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthPermissionInfoRespVO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthSmsLoginReqVO;
import com.shengyu.module.platform.controller.platform.auth.vo.AuthSmsSendReqVO;
import com.shengyu.module.platform.convert.auth.AuthConvert;
import com.shengyu.module.platform.dal.dataobject.permission.MenuDO;
import com.shengyu.module.platform.dal.dataobject.permission.PlatformRoleDO;
import com.shengyu.module.platform.dal.dataobject.user.PlatformUserDO;
import com.shengyu.module.platform.service.auth.PlatformAuthService;
import com.shengyu.module.platform.service.permission.PlatformMenuService;
import com.shengyu.module.platform.service.permission.PlatformPermissionService;
import com.shengyu.module.platform.service.permission.PlatformRoleService;
import com.shengyu.module.platform.service.user.PlatformUserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import jakarta.annotation.Resource;
import jakarta.annotation.security.PermitAll;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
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
public class PlatformAuthController {

    @Resource
    private PlatformAuthService authService;
    @Resource
    private com.shengyu.module.platform.service.social.SocialClientService socialClientService;
    @Resource
    private PlatformUserService platformUserService;
    @Resource
    private PlatformRoleService platformRoleService;
    @Resource
    private PlatformMenuService platformMenuService;
    @Resource
    private PlatformPermissionService platformPermissionService;
    @Resource
    private SecurityProperties securityProperties;

    @GetMapping("/login-config")
    @PermitAll
    @Operation(summary = "获取平台端自身登录安全配置（platform_config）")
    public CommonResult<TenantLoginConfigController.PlatformLoginConfigVO> getLoginConfig() {
        return success(authService.getPlatformLoginConfig());
    }

    @PostMapping("/login")
    @PermitAll
    @Operation(summary = "使用账号密码登录")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> login(@RequestBody @Valid AuthLoginReqVO reqVO) {
        return success(authService.login(reqVO));
    }

    @PostMapping("/logout")
    @PermitAll
    @Operation(summary = "登出系统")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<Boolean> logout(HttpServletRequest request) {
        String token = SecurityFrameworkUtils.obtainAuthorization(request,
            securityProperties.getTokenHeader(), securityProperties.getTokenParameter());
        if (StrUtil.isNotBlank(token)) {
            authService.logout(token, LoginLogTypeEnum.LOGOUT_SELF.getType());
        }
        return success(true);
    }

    @PostMapping("/refresh-token")
    @PermitAll
    @Operation(summary = "刷新令牌")
    @Parameter(name = "refreshToken", description = "刷新令牌", required = true)
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> refreshToken(@RequestParam("refreshToken") String refreshToken) {
        return success(authService.refreshToken(refreshToken));
    }

    @GetMapping("/get-permission-info")
    @Operation(summary = "获取登录用户的权限信息")
    public CommonResult<AuthPermissionInfoRespVO> getPermissionInfo() {
        // 获得用户信息
        PlatformUserDO user = platformUserService.getUser(getPlatformLoginUserId());
        if (user == null) {
            return success(null);
        }
        List<PlatformRoleDO> roles = Collections.emptyList();
        Set<Long> menuIds;
        boolean superAdmin = platformUserService.hasSuperAdmin(user.getId());
        // 如果是管理员的情况下，获取全部菜单编号
        if (superAdmin) {
            menuIds = convertSet(platformMenuService.getMenuList(), MenuDO::getId);
        } else {
            // 1.2 获得角色列表
            Set<Long> roleIds = platformPermissionService.getUserRoleIdListByUserId(getPlatformLoginUserId());
            if (CollUtil.isEmpty(roleIds)) {
                return success(AuthConvert.INSTANCE.convert(user, Collections.emptyList(), Collections.emptyList()));
            }
            roles = platformRoleService.getRoleList(roleIds);
            // 移除禁用的角色
            roles.removeIf(role -> !CommonStatusEnum.ENABLE.getStatus().equals(role.getStatus()));

            // 1.3 获得菜单列表
            menuIds = platformPermissionService.getRoleMenuListByRoleId(convertSet(roles, PlatformRoleDO::getId));
        }
        if (CollUtil.isEmpty(menuIds)) {
            return success(AuthConvert.INSTANCE.convert(user, roles, Collections.emptyList()));
        }
        List<MenuDO> menuList = platformMenuService.getMenuList(menuIds);
        // 移除禁用的菜单
        menuList.removeIf(menu -> !CommonStatusEnum.ENABLE.getStatus().equals(menu.getStatus()));
        if (!superAdmin && CollUtil.isNotEmpty(menuList)) {
            menuList = filterAccessibleMenus(menuList, menuIds);
        }

        // 2. 拼接结果返回
        return success(AuthConvert.INSTANCE.convert(user, roles, menuList));
    }

    /**
     * 过滤「有菜单但无任何页面查询权限」的幽灵菜单，并裁剪空目录，确保菜单可见性与接口鉴权闭环
     */
    private List<MenuDO> filterAccessibleMenus(List<MenuDO> assignedMenus, Set<Long> assignedMenuIds) {
        List<MenuDO> allMenus = platformMenuService.getMenuList();
        Map<Long, List<Long>> queryButtonIdsByParent = new HashMap<>();
        for (MenuDO item : allMenus) {
            if (!CommonStatusEnum.ENABLE.getStatus().equals(item.getStatus())
                    || !Objects.equals(item.getType(), MenuTypeEnum.BUTTON.getType())) {
                continue;
            }
            String perm = item.getPermission();
            if (StrUtil.isNotBlank(perm) && (perm.endsWith(":query") || perm.endsWith(":page")
                    || perm.endsWith(":list") || perm.endsWith(":get") || perm.endsWith(":overview"))) {
                queryButtonIdsByParent.computeIfAbsent(item.getParentId(), k -> new ArrayList<>()).add(item.getId());
            }
        }
        Set<Long> accessibleMenuIds = new HashSet<>();
        List<MenuDO> stage1 = new ArrayList<>(assignedMenus.size());
        for (MenuDO menu : assignedMenus) {
            if (Objects.equals(menu.getType(), MenuTypeEnum.MENU.getType())) {
                List<Long> requiredQueryButtons = queryButtonIdsByParent.get(menu.getId());
                if (CollUtil.isNotEmpty(requiredQueryButtons)
                        && requiredQueryButtons.stream().noneMatch(assignedMenuIds::contains)) {
                    continue;
                }
                accessibleMenuIds.add(menu.getId());
            }
            stage1.add(menu);
        }
        Map<Long, MenuDO> menuById = new HashMap<>(stage1.size());
        for (MenuDO m : stage1) {
            menuById.put(m.getId(), m);
        }
        Set<Long> reachableDirIds = new HashSet<>();
        for (MenuDO m : stage1) {
            if (!Objects.equals(m.getType(), MenuTypeEnum.MENU.getType())) {
                continue;
            }
            Long pid = m.getParentId();
            while (pid != null && pid > 0 && menuById.containsKey(pid)) {
                if (!reachableDirIds.add(pid)) {
                    break;
                }
                pid = menuById.get(pid).getParentId();
            }
        }
        List<MenuDO> result = new ArrayList<>(stage1.size());
        for (MenuDO m : stage1) {
            if (Objects.equals(m.getType(), MenuTypeEnum.DIR.getType()) && !reachableDirIds.contains(m.getId())) {
                continue;
            }
            if (Objects.equals(m.getType(), MenuTypeEnum.BUTTON.getType())
                    && !accessibleMenuIds.contains(m.getParentId())) {
                continue;
            }
            result.add(m);
        }
        return result;
    }

    // ========== 短信登录相关 ==========

    @PostMapping("/sms-login")
    @PermitAll
    @Operation(summary = "使用短信验证码登录")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<AuthLoginRespVO> smsLogin(@RequestBody @Valid AuthSmsLoginReqVO reqVO) {
        return success(authService.smsLogin(reqVO));
    }

    @PostMapping("/send-sms-code")
    @PermitAll
    @Operation(summary = "发送手机验证码")
    @OperateLog(enable = false) // 避免 Post 请求被记录操作日志
    public CommonResult<Boolean> sendLoginSmsCode(@RequestBody @Valid AuthSmsSendReqVO reqVO) {
        authService.sendSmsCode(reqVO);
        return success(true);
    }

    @PostMapping("/send-email-code")
    @PermitAll
    @Operation(summary = "发送找回密码邮箱验证码")
    @OperateLog(enable = false)
    public CommonResult<Boolean> sendResetPasswordEmailCode(
            @RequestBody @Valid com.shengyu.module.platform.controller.platform.auth.vo.AuthResetPasswordEmailSendReqVO reqVO) {
        authService.sendResetPasswordEmailCode(reqVO.getEmail());
        return success(true);
    }

    @PostMapping("/reset-password")
    @PermitAll
    @Operation(summary = "忘记密码重置（支持邮箱验证码或手机短信验证码）")
    @OperateLog(enable = false)
    public CommonResult<Boolean> resetPassword(
            @RequestBody @Valid com.shengyu.module.platform.controller.platform.auth.vo.AuthResetPasswordReqVO reqVO) {
        if (StrUtil.isNotBlank(reqVO.getEmail())) {
            authService.resetPasswordByEmail(reqVO.getEmail(), reqVO.getCode(), reqVO.getPassword());
        } else if (StrUtil.isNotBlank(reqVO.getMobile())) {
            authService.resetPasswordByMobile(reqVO.getMobile(), reqVO.getCode(), reqVO.getPassword());
        } else {
            throw com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0(
                    com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                    "邮箱或手机号不能为空");
        }
        return success(true);
    }

    // ========== 社交登录相关 ==========

    @GetMapping("/social-auth-redirect")
    @PermitAll
    @Operation(summary = "社交授权的跳转")
    @io.swagger.v3.oas.annotations.Parameters({
            @Parameter(name = "type", description = "社交类型", required = true),
            @Parameter(name = "redirectUri", description = "回调路径")
    })
    public CommonResult<String> socialLogin(@RequestParam("type") Integer type,
                                            @RequestParam("redirectUri") String redirectUri) {
        return success(socialClientService.getAuthorizeUrl(
                type, com.shengyu.framework.common.enums.UserTypeEnum.PLATFORM.getValue(), redirectUri));
    }

    @PostMapping("/social-login")
    @PermitAll
    @Operation(summary = "社交快捷登录，使用 code 授权码", description = "适合未登录的用户，但是社交账号已绑定用户")
    @OperateLog(enable = false)
    public CommonResult<AuthLoginRespVO> socialQuickLogin(@RequestBody @Valid com.shengyu.module.platform.controller.platform.auth.vo.AuthSocialLoginReqVO reqVO) {
        return success(authService.socialLogin(reqVO));
    }

}
