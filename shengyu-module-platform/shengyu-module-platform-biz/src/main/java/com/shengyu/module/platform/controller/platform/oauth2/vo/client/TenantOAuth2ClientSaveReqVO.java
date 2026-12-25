package com.shengyu.module.platform.controller.platform.oauth2.vo.client;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.List;

@Schema(description = "管理后台 - 租户 OAuth2 客户端覆盖配置保存 Request VO")
@Data
public class TenantOAuth2ClientSaveReqVO {

    @Schema(description = "编号（更新时必传）", example = "1")
    private Long id;

    @Schema(description = "租户编号", requiredMode = Schema.RequiredMode.REQUIRED, example = "1")
    @NotNull(message = "租户编号不能为空")
    private Long tenantId;

    @Schema(description = "客户端编号", requiredMode = Schema.RequiredMode.REQUIRED, example = "tenant")
    @NotEmpty(message = "客户端编号不能为空")
    private String clientId;

    @Schema(description = "客户端密钥（空 = 沿用全局）", example = "admin123")
    private String secret;

    @Schema(description = "应用名", example = "租户 PC 覆盖配置")
    private String name;

    @Schema(description = "状态（0 开启 1 停用）", requiredMode = Schema.RequiredMode.REQUIRED, example = "0")
    @NotNull(message = "状态不能为空")
    private Integer status;

    @Schema(description = "访问令牌的有效期（秒）", requiredMode = Schema.RequiredMode.REQUIRED, example = "1800")
    @NotNull(message = "访问令牌的有效期不能为空")
    @Min(value = 60, message = "访问令牌的有效期至少 60 秒")
    private Integer accessTokenValiditySeconds;

    @Schema(description = "刷新令牌的有效期（秒）", requiredMode = Schema.RequiredMode.REQUIRED, example = "43200")
    @NotNull(message = "刷新令牌的有效期不能为空")
    @Min(value = 300, message = "刷新令牌的有效期至少 300 秒")
    private Integer refreshTokenValiditySeconds;

    @Schema(description = "可重定向的 URI 地址（空 = 沿用全局）", example = "[\"https://a.example.com\"]")
    private List<String> redirectUris;

}
