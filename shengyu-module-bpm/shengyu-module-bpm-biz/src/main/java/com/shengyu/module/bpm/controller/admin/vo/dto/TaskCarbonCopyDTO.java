package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务抄送?DTO
 *
 * @author 圣钰科技
 * @since 2025-03-30
 */
@Getter
@Setter
public class TaskCarbonCopyDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    @PositiveOrZero
    private Long instanceId;

    @Schema(description = "流程任务ID")
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "用户ID列表")
    @NotEmpty
    private List<String> userIds;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    //todo 手动抄送此字段前端尚未对接
    @Schema(description = "抄送人需要提交")
    private Boolean ccSubmit = false;

}

