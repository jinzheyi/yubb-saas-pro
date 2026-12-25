package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import java.util.Map;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 执行流程任务DTO
 *
 * @author 圣钰科技
 * @since 2023-12-17
 */
@Getter
@Setter
public class ExecuteTaskDTO {

    @Schema(description = "流程任务ID")
    @NotNull
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "执行参数")
    private Map<String, Object> args;

    @Schema(description = "附件文件ID列表")
    private List<Long> fileIds;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    @Schema(description = "审批意见")
    private String opinion;

}

