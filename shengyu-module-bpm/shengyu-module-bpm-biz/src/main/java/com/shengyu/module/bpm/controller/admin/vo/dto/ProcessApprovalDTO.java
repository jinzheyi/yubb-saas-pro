package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程审批 DTO
 */
@Getter
@Setter
public class ProcessApprovalDTO {

    @Schema(description = "流程实例ID")
    @NotNull
    @PositiveOrZero
    private Long instanceId;

    @Schema(description = "流程任务ID")
    private Long taskId;

    @Schema(description = "意见评论")
    @NotBlank
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    @Schema(description = "终止流程")
    private boolean termination;

    @Schema(description = "审批手写签名/签章图片 URL")
    private String signatureUrl;

}

