package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmInstanceSimpleVO {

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

    @Schema(description = "当前所在节点名称")
    private String currentNodeName;

    @Schema(description = "流程实例期望完成时间")
    private Date expireTime;

    @Schema(description = "流程实例状态")
    private Integer instanceState;

    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "处理耗时")
    private Long duration;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "创建时间")
    private Date createTime;

    @Schema(description = "任务id")
    private Long taskId;

    @Schema(description = "业务key")
    private String businessKey;

}

