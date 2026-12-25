package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 任务收回 DTO
 */
@Getter
@Setter
public class TaskReclaimDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    @PositiveOrZero
    private Long instanceId;

    @Schema(description = "流程任务ID")
    @NotNull(message = "流程任务id不能为空")
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "审批意见")
    private String opinion;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

}

