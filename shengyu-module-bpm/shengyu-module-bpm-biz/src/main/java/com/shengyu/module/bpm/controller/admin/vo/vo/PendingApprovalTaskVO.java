package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import io.swagger.v3.oas.annotations.media.Schema;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;

import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程待审批任务VO
 *
 * @author 圣钰科技
 * @since 2023-12-11
 */
@Getter
@Setter
public class PendingApprovalTaskVO {

    @Schema(description = "流程ID")
    private Long processId;

    @Schema(description = "流程名称")
    private String processName;

    @Schema(description = "流程类型")
    private String processType;

    @Schema(description = "模型路径")
    private String processModeName;

    @Schema(description = "模型key")
    private String businessKey;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "当前状态")
    private Integer instanceState;

    @Schema(description = "发起")
    private String launchBy;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "发起时间")
    private Date launchTime;

    @Schema(description = "当前任务ID")
    private Long taskId;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "创建时间")
    private Date createTime;

    @Schema(description = "当前任务名称")
    private String taskName;

    @Schema(description = "任务 key 唯一标识")
    private String taskKey;
    /**
     * 任务类型 {@link TaskType}
     */
    @Schema(description = "任务类型")
    protected Integer taskType;
    /**
     * 参与方式 {@link PerformType}
     */
    @Schema(description = "参与方式")
    protected Integer performType;

    @Schema(description = "委托")
    protected String assignor;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "期望任务完成时间")
    protected Date expireTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "提醒时间")
    protected Date remindTime;

    @Schema(description = "提醒次数")
    protected Integer remindRepeat;

    @Schema(description = "当前流程任务ID（用于查询待处理者）")
    protected Long currentTaskId;

    @Schema(description = "任务处理者信息")
    protected List<BpmTaskActor> taskActorList;

    @Schema(description = "流程标题（为空时展示流程名称）")
    private String title;

    @Schema(description = "是否加急")
    private Boolean urgent;

}

