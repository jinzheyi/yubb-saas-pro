package com.shengyu.module.system.controller.admin.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Schema(description = "租户端 - 动态登录方式与风格配置 Response VO")
@Data
public class TenantLoginConfigRespVO {

    @Schema(description = "解析命中的租户编号（按 tenantId 或自定义域名匹配）", example = "1")
    private Long tenantId;

    @Schema(description = "解析命中的租户名称", example = "圣钰科技")
    private String tenantName;

    @Schema(description = "是否覆盖全局配置", example = "false")
    private Boolean overrideGlobal = Boolean.FALSE;

    @Schema(description = "租户 Web 端是否启用图形滑动验证码（独立于平台端）", example = "true")
    private Boolean captchaEnable;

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

    // ========== 低代码登录页视觉风格配置 ==========
    @Schema(description = "是否启用自定义登录页风格", example = "false")
    private Boolean customStyleEnable = Boolean.FALSE;

    @Schema(description = "布局风格：classic-split / centered-glass / minimal-tech", example = "classic-split")
    private String layoutStyle = "classic-split";

    @Schema(description = "自定义系统标题")
    private String systemTitle;

    @Schema(description = "自定义 Logo 图片 URL")
    private String logoUrl;

    @Schema(description = "自定义背景图 URL")
    private String backgroundUrl;

    @Schema(description = "背景色/CSS 渐变")
    private String backgroundColor = "linear-gradient(135deg, #0f172a 0%, #1e293b 48%, #312e81 100%)";

    @Schema(description = "主题主色", example = "#409EFF")
    private String primaryColor = "#409EFF";

    @Schema(description = "登录卡片透明度（50~100）", example = "94")
    private Integer cardOpacity = 94;

    @Schema(description = "登录卡片毛玻璃模糊度（0~24）", example = "14")
    private Integer cardBlur = 14;

    @Schema(description = "主欢迎语")
    private String welcomeTitle;

    @Schema(description = "副标题/企业标语")
    private String welcomeSubtitle;

    @Schema(description = "页脚版权/备案文案")
    private String footerText;

}
