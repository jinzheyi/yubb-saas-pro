package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

@Schema(description = "管理后台 - AI 审单 Request VO")
@Data
public class BpmAiReviewReqVO {

    @Schema(description = "流程实例编号", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "流程实例编号不能为空")
    private Long instanceId;

    @Schema(description = "当前任务编号（可选，用于定位当前节点名称）")
    private Long taskId;

    @Schema(description = "补充审单要求（可选）")
    @Size(max = 1000, message = "补充审单要求不能超过 1000 个字符")
    private String customPrompt;
}
