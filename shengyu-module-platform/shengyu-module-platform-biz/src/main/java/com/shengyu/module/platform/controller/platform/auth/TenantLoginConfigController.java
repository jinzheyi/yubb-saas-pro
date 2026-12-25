package com.shengyu.module.platform.controller.platform.auth;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.infra.api.config.ConfigApi;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "平台端 - 登录安全与租户登录方式动态配置")
@RestController
@RequestMapping("/system/tenant-login-config")
@Validated
public class TenantLoginConfigController {

    public static final String CONFIG_KEY = "tenant.login.config";
    public static final String PLATFORM_CONFIG_KEY = "platform_config";

    @Resource
    private ConfigApi configApi;

    @Value("${shengyu.captcha.enable:true}")
    private Boolean defaultCaptchaEnable;

    @GetMapping("/get")
    @Operation(summary = "获取租户全局默认登录方式与风格配置")
    @PreAuthorize("@ps.hasPermission('infra:config:query')")
    public CommonResult<TenantLoginConfigVO> get() {
        String raw = configApi.getConfigValueByKey(CONFIG_KEY);
        if (StrUtil.isBlank(raw)) {
            TenantLoginConfigVO vo = new TenantLoginConfigVO();
            vo.setCaptchaEnable(defaultCaptchaEnable);
            return success(vo);
        }
        TenantLoginConfigVO parsed = JsonUtils.parseObject(raw, TenantLoginConfigVO.class);
        if (parsed == null) {
            parsed = new TenantLoginConfigVO();
        }
        if (parsed.getCaptchaEnable() == null) {
            parsed.setCaptchaEnable(defaultCaptchaEnable);
        }
        return success(parsed);
    }

    @PutMapping("/update")
    @Operation(summary = "更新租户全局默认登录方式与风格配置（实时生效，无需重启）")
    @PreAuthorize("@ps.hasPermission('infra:config:update')")
    public CommonResult<Boolean> update(@RequestBody @Valid TenantLoginConfigVO reqVO) {
        configApi.saveOrUpdateConfig(
                "login",
                "租户端登录方式配置",
                CONFIG_KEY,
                JsonUtils.toJsonString(reqVO),
                Boolean.TRUE,
                "控制租户 Web 端与 App 端默认登录方式、验证码开关、默认视觉风格及找回密码/注册验证通道（无需重启）");
        return success(true);
    }

    @GetMapping("/get-platform")
    @Operation(summary = "获取平台端自身登录安全配置（platform_config）")
    @PreAuthorize("@ps.hasPermission('infra:config:query')")
    public CommonResult<PlatformLoginConfigVO> getPlatform() {
        String raw = configApi.getConfigValueByKey(PLATFORM_CONFIG_KEY);
        PlatformLoginConfigVO vo = StrUtil.isNotBlank(raw)
                ? JsonUtils.parseObject(raw, PlatformLoginConfigVO.class)
                : null;
        if (vo == null) {
            vo = new PlatformLoginConfigVO();
        }
        if (vo.getCaptchaEnable() == null) {
            vo.setCaptchaEnable(defaultCaptchaEnable);
        }
        return success(vo);
    }

    @PutMapping("/update-platform")
    @Operation(summary = "更新平台端自身登录安全配置（platform_config，不与租户端共享）")
    @PreAuthorize("@ps.hasPermission('infra:config:update')")
    public CommonResult<Boolean> updatePlatform(@RequestBody @Valid PlatformLoginConfigVO reqVO) {
        configApi.saveOrUpdateConfig(
                "login",
                "平台端自身登录安全配置",
                PLATFORM_CONFIG_KEY,
                JsonUtils.toJsonString(reqVO),
                Boolean.TRUE,
                "独立控制平台运营端自身图形验证码与登录安全策略（不与租户端共享）");
        return success(true);
    }

    @Data
    public static class PlatformLoginConfigVO {
        /**
         * 平台运营端是否开启图形滑动验证码（独立于租户端）
         */
        @NotNull(message = "平台端验证码开关不能为空")
        private Boolean captchaEnable = Boolean.TRUE;
    }

    @Data
    public static class TenantScopedLoginConfigReqVO {
        @NotNull(message = "租户编号不能为空")
        private Long id;
        /**
         * 绑定域名（仅在 updateWebsite 为 true 时同步更新 tenant.website）
         */
        private String website;
        private Boolean updateWebsite;
        @Valid
        @NotNull(message = "登录配置不能为空")
        private TenantLoginConfigVO loginConfig;
    }

    @Data
    public static class TenantLoginConfigVO {
        /**
         * 单个租户是否启用独立覆盖（false 时继承全局 tenant.login.config）
         */
        private Boolean overrideGlobal = Boolean.FALSE;
        /**
         * 租户 Web 端是否开启图形滑动验证码（独立于平台端）
         */
        private Boolean captchaEnable = Boolean.TRUE;
        /**
         * 第一主登录方式：email（邮箱账号密码，默认） / mobile（手机短信验证码）
         */
        @NotEmpty(message = "主登录方式不能为空")
        private String primaryLoginMode = "email";
        private Boolean enableEmailLogin = Boolean.TRUE;
        private Boolean enableSmsLogin = Boolean.FALSE;
        private Boolean enableQrLogin = Boolean.TRUE;
        private Boolean enableSocialLogin = Boolean.TRUE;
        /**
         * 找回/重置密码验证通道：email（邮箱验证码，默认） / mobile（短信验证码）
         */
        @NotEmpty(message = "找回密码方式不能为空")
        private String resetPasswordMode = "email";
        /**
         * 注册验证通道：email（邮箱验证码，默认） / mobile（短信验证码）
         */
        @NotEmpty(message = "注册方式不能为空")
        private String registerMode = "email";

        // ========== 低代码登录页视觉风格配置 ==========
        private Boolean customStyleEnable = Boolean.FALSE;
        /**
         * 布局风格：classic-split（经典左右分栏） / centered-glass（居中毛玻璃） / minimal-tech（极简深色科技）
         */
        private String layoutStyle = "classic-split";
        private String systemTitle;
        private String logoUrl;
        private String backgroundUrl;
        private String backgroundColor = "linear-gradient(135deg, #0f172a 0%, #1e293b 48%, #312e81 100%)";
        private String primaryColor = "#409EFF";
        private Integer cardOpacity = 94;
        private Integer cardBlur = 14;
        private String welcomeTitle;
        private String welcomeSubtitle;
        private String footerText;
    }

}
