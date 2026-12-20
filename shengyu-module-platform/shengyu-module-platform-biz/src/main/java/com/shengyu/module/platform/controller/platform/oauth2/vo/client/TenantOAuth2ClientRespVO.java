package com.shengyu.module.platform.controller.platform.oauth2.vo.client;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.List;

@Schema(description = "管理后台 - 租户 OAuth2 客户端覆盖配置 Response VO")
@Data
public class TenantOAuth2ClientRespVO {

    @Schema(description = "编号", requiredMode = Schema.RequiredMode.REQUIRED, example = "1")
    private Long id;

    @Schema(description = "租户编号", requiredMode = Schema.RequiredMode.REQUIRED, example = "1")
    private Long tenantId;

    @Schema(description = "客户端编号", requiredMode = Schema.RequiredMode.REQUIRED, example = "tenant")
    private String clientId;

    @Schema(description = "客户端密钥（空 = 沿用全局）", example = "admin123")
    private String secret;

    @Schema(description = "应用名", example = "租户 PC 覆盖配置")
    private String name;

    @Schema(description = "状态（0 开启 1 停用）", requiredMode = Schema.RequiredMode.REQUIRED, example = "0")
    private Integer status;

    @Schema(description = "访问令牌的有效期（秒）", requiredMode = Schema.RequiredMode.REQUIRED, example = "1800")
    private Integer accessTokenValiditySeconds;

    @Schema(description = "刷新令牌的有效期（秒）", requiredMode = Schema.RequiredMode.REQUIRED, example = "43200")
    private Integer refreshTokenValiditySeconds;

    @Schema(description = "可重定向的 URI 地址（空 = 沿用全局）", example = "[\"https://a.example.com\"]")
    private List<String> redirectUris;

    @Schema(description = "创建时间", requiredMode = Schema.RequiredMode.REQUIRED)
    private LocalDateTime createTime;

}
