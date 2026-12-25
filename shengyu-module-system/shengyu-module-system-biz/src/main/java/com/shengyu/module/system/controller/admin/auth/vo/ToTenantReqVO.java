package com.shengyu.module.system.controller.admin.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * @author 圣钰科技
 * @description: 跳转到目标租户的请求 VO
 * @date 2024/3/31 11:42
 */
@Schema(description = "管理后台 - 跳转到目标租户的请求 VO")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ToTenantReqVO {

    @Schema(description = "租户id", requiredMode = Schema.RequiredMode.REQUIRED, example = "10")
    @NotNull(message = "{validation.auth.target_tenant_id.required}")
    private String id;

}
