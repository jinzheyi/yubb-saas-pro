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
 * 传阅任务已阅 DTO
 *
 * @author 圣钰科技
 * @since 2025-03-30
 */
@Getter
@Setter
public class TaskCirculateViewDTO {

    @Schema(description = "任务参与者记录ID")
    @NotNull(message = "任务参与者记录ID不能为空")
    @PositiveOrZero
    private Long hisTaskActorId;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

}

