package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmInstanceVO {

    @Schema(description = "流程ID")
    private Long id;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "发起人ID")
    private String createId;

    @Schema(description = "创建人名称")
    private String createBy;

    @Schema(description = "流程定义ID")
    private Long processId;

    @Schema(description = "流程类型")
    private String processType;

    @Schema(description = "流程定义名称")
    private String processName;

    @Schema(description = "模型路径")
    private String processModeName;

    @Schema(description = "模型key")
    private String businessKey;

    @Schema(description = "当前所在在节点名")
    private String currentNodeName;

    @Schema(description = "流程实例期望完成时间")
    private Date expireTime;

    @Schema(description = "流程实例状态")
    private Integer instanceState;

    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "处理耗时")
    protected Long duration;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "创建时间")
    private Date createTime;

    @Schema(description = "任务id列表，会签情况下会有多个")
    protected List<Long> taskId;

    /**
     * 任务 key 唯一标识
     */
    @Schema(description = "任务 key 唯一标识")
    private String taskKey;

    @Schema(description = "任务处理者信息")
    protected List<BpmTaskActor> taskActorList;

    @Schema(description = "流程标题（为空时展示流程名称）")
    private String title;

    @Schema(description = "是否加急")
    private Boolean urgent;

}

