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
 * 驳回流程任务DTO
 *
 * @author 圣钰科技
 * @since 2023-12-31
 */
@Getter
@Setter
public class RejectTaskDTO {

    @Schema(description = "流程任务ID")
    @NotNull
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "驳回到指定节点key（当驳回策略3，驳回到指定节点 该参数有效）")
    private String nodeKey;

    @Schema(description = "执行参数")
    private Map<String, Object> args;

    @Schema(description = "原因")
    private String reason;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

}

