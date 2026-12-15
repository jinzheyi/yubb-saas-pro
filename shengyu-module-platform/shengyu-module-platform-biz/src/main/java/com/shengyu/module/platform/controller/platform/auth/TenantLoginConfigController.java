package com.shengyu.module.platform.controller.platform.auth;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.infra.api.config.ConfigApi;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import javax.validation.Valid;
import javax.validation.constraints.NotEmpty;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "平台端 - 租户登录方式动态配置")
@RestController
@RequestMapping("/system/tenant-login-config")
@Validated
public class TenantLoginConfigController {

    public static final String CONFIG_KEY = "tenant.login.config";

    @Resource
    private ConfigApi configApi;

    @GetMapping("/get")
    @Operation(summary = "获取租户登录方式配置")
    @PreAuthorize("@ps.hasPermission('infra:config:query')")
    public CommonResult<TenantLoginConfigVO> get() {
        String raw = configApi.getConfigValueByKey(CONFIG_KEY);
        if (StrUtil.isBlank(raw)) {
            return success(new TenantLoginConfigVO());
        }
        TenantLoginConfigVO parsed = JsonUtils.parseObject(raw, TenantLoginConfigVO.class);
        return success(parsed != null ? parsed : new TenantLoginConfigVO());
    }

    @PutMapping("/update")
    @Operation(summary = "更新租户登录方式配置（实时生效，无需重启）")
    @PreAuthorize("@ps.hasPermission('infra:config:update')")
    public CommonResult<Boolean> update(@RequestBody @Valid TenantLoginConfigVO reqVO) {
        configApi.saveOrUpdateConfig(
                "login",
                "租户端登录方式配置",
                CONFIG_KEY,
                JsonUtils.toJsonString(reqVO),
                Boolean.TRUE,
                "控制租户 Web 端与 App 端默认登录方式、登录入口开关及找回密码/注册验证通道（无需重启）");
        return success(true);
    }

    @Data
    public static class TenantLoginConfigVO {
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
    }

}
