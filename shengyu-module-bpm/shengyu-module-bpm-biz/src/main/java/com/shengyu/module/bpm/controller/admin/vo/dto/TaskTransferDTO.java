package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import java.util.stream.Collectors;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务转交（转办、委派、代理） DTO
 *
 * @author 圣钰科技
 * @since 2025-08-16
 */
@Getter
@Setter
public class TaskTransferDTO {

    @Schema(description = "流程任务ID")
    @NotNull
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "类型 0:转办 1:委派 2:代理")
    @NotNull
    private Integer type;

    @Schema(description = "流程任务处理人列表，转办委派一个人，代理人允许多个")
    @NotEmpty
    private List<TaskAssigneeDTO> assigneeList;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    public List<BpmCreator> toBpmCreators() {
        return assigneeList.stream().map(TaskAssigneeDTO::toBpmCreator).collect(Collectors.toList());
    }
}

