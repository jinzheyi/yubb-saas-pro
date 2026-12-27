package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

import java.util.List;

/**
 * 流程任务减签 DTO
 *
 * @author 圣钰科技
 */
@Getter
@Setter
public class TaskRemoveActorDTO {

    @Schema(description = "流程任务ID")
    @NotNull(message = "流程任务ID不能为空")
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "被减签的参与者ID列表（至少需保留一位审批人）")
    @NotEmpty(message = "请选择需要减签的审批人")
    private List<String> actorIds;

    @Schema(description = "减签说明/意见")
    private String content;

    @Schema(description = "附件数据（图片、文档等）")
    @Valid
    private List<FileArgs> fileArgs;
}
