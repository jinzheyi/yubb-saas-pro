package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.common.core.CcArgs;
import com.shengyu.framework.bpm.common.core.CirculateArgs;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import io.swagger.v3.oas.annotations.media.Schema;
import com.fasterxml.jackson.annotation.JsonFormat;

import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务VO
 *
 * @author 圣钰科技
 * @since 2023-12-11
 */
@Getter
@Setter
public class ProcessTaskVO {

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

    @Schema(description = "当前所在节点名称")
    private String currentNodeName;

    @Schema(description = "当前所在节点key")
    private String currentNodeKey;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "当前状态")
    private Integer instanceState;

    @Schema(description = "发起人ID")
    private String createId;

    @Schema(description = "发起人名称")
    private String createBy;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "创建时间")
    private Date createTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "期望完成时间")
    private Date expireTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "处理耗时")
    private Long duration;

    @Schema(description = "任务参与者记录id")
    private Long hisTaskActorId;

    @Schema(description = "模型第一个节点key")
    private String firstNodeKey;

    @Schema(description = "当前任务ID")
    private List<Long> taskId;

    /**
     * 任务类型 {@link TaskType}
     */
    @Schema(description = "任务类型")
    private Integer taskType;

    @Schema(description = "历史任务ID")
    private Long hisTaskId;

    @Schema(description = "扩展信息配置")
    private String extend;

    @Schema(description = "传阅的配置")
    private CirculateArgs circulateArgs;

    @Schema(description = "抄送的配置")
    private CcArgs ccArgs;

    @Schema(description = "是否已阅 0，否 1，是")
    private Integer viewed;

    @Schema(description = "任务处理者信息")
    protected List<BpmTaskActor> taskActorList;

    @Schema(description = "流程标题（为空时展示流程名称）")
    private String title;

    @Schema(description = "是否加急")
    private Boolean urgent;

}

