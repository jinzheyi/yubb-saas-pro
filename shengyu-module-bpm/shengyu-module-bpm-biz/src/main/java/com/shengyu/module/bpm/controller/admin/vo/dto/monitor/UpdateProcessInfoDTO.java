package com.shengyu.module.bpm.controller.admin.vo.dto.monitor;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/**
 * 运维修改流程基础信息（名称/分类），仅影响后续新发起的实例，不改历史实例名称
 */
@Getter
@Setter
public class UpdateProcessInfoDTO {

    @Schema(description = "流程实例ID（用于定位所属流程模型）")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

    @Schema(description = "流程名称（为空则不修改）")
    @Size(max = 128, message = "流程名称长度不能超过 128")
    private String processName;

    @Schema(description = "流程分类ID（为空则不修改）")
    private Long categoryId;

}
