package com.shengyu.module.bpm.api.model.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.io.Serializable;
import java.time.LocalDateTime;

@Data
@Schema(description = "流程审批记录信息")
public class ApiProcessApprovalVO implements Serializable {

    private static final long serialVersionUID = 1L;

    @Schema(description = "主键ID")
    private Long id;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "任务ID")
    private Long taskId;

    @Schema(description = "任务名称")
    private String taskName;

    @Schema(description = "操作人ID")
    private String creator;

    @Schema(description = "操作人名称")
    private String creatorName;

    @Schema(description = "创建时间")
    private LocalDateTime createTime;

    @Schema(description = "任务状态")
    private Integer taskState;

    @Schema(description = "审批意见")
    private String content;
}
