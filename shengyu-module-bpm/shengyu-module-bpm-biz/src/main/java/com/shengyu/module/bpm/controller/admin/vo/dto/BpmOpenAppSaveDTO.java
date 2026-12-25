package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.LocalDateTime;

@Schema(description = "流程 OpenAPI 应用保存 DTO")
@Data
public class BpmOpenAppSaveDTO {

    @Schema(description = "编号（新增为空，重置密钥时必填）")
    private Long id;

    @Schema(description = "应用名称", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "应用名称不能为空")
    @Size(max = 100, message = "应用名称不能超过 100 字符")
    private String name;

    @Schema(description = "状态：0 开启 1 禁用")
    private Integer status;

    @Schema(description = "授权范围，逗号分隔（process:start,process:query,task:approve,task:reject），* 为全部")
    private String scopes;

    @Schema(description = "IP 白名单，逗号分隔，空表示不限制")
    private String allowedIps;

    @Schema(description = "密钥过期时间，空表示长期有效")
    private LocalDateTime expireTime;

    @Schema(description = "备注")
    private String remark;
}
