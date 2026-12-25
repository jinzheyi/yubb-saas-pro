package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

@Schema(description = "流程套打模板保存 DTO")
@Data
public class BpmPrintTemplateSaveDTO {

    @Schema(description = "编号（新增为空）")
    private Long id;

    @Schema(description = "关联表单模板ID（空表示通用模板）")
    private Long formTemplateId;

    @Schema(description = "模板名称", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "模板名称不能为空")
    @Size(max = 100, message = "模板名称不能超过 100 字符")
    private String name;

    @Schema(description = "套打 HTML 模板（支持 ${fieldKey} 占位符）", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "套打模板内容不能为空")
    private String content;

    @Schema(description = "纸张：A4/A5/letter")
    private String paper = "A4";

    @Schema(description = "是否该表单默认套打模板")
    private Boolean isDefault;

    @Schema(description = "状态：0 开启 1 禁用")
    private Integer status;

    @Schema(description = "备注")
    private String remark;
}
