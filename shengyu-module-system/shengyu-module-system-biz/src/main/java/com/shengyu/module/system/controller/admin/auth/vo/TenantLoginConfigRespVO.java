package com.shengyu.module.system.controller.admin.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Schema(description = "租户端 - 动态登录方式配置 Response VO")
@Data
public class TenantLoginConfigRespVO {

    @Schema(description = "第一主登录方式：email / mobile", example = "email")
    private String primaryLoginMode = "email";

    @Schema(description = "是否启用邮箱密码登录", example = "true")
    private Boolean enableEmailLogin = Boolean.TRUE;

    @Schema(description = "是否启用手机验证码登录", example = "false")
    private Boolean enableSmsLogin = Boolean.FALSE;

    @Schema(description = "是否启用 App 扫码登录", example = "true")
    private Boolean enableQrLogin = Boolean.TRUE;

    @Schema(description = "是否启用第三方社交登录", example = "true")
    private Boolean enableSocialLogin = Boolean.TRUE;

    @Schema(description = "找回密码验证方式：email / mobile", example = "email")
    private String resetPasswordMode = "email";

    @Schema(description = "自助注册验证方式：email / mobile", example = "email")
    private String registerMode = "email";

}
