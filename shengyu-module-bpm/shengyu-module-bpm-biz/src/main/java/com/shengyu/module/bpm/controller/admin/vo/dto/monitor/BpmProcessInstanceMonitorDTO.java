package com.shengyu.module.bpm.controller.admin.vo.dto.monitor;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmProcessInstanceMonitorDTO {

    @Schema(description = "流程分类ID")
    protected Long processCategoryId;

    @Schema(description = "流程模型ID")
    private Long processId;

    @Schema(description = "流程定义名称")
    protected String processName;

    @Schema(description = "模型key列表")
    private List<String> businessKeyList;

    @Schema(description = "当前所在节点名称")
    protected String currentNodeName;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "流程实例状态 -1:暂存待审 0:审批中 1:审批通过 2:审批拒绝 3:撤销审批 4:超时结束 5:强制终止")
    private List<Integer> instanceState;

    @Schema(description = "发起人ID")
    private String createId;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "开始时间")
    private Date beginTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "业务数据  ")
    protected String businessData;

    @Schema(description = "是否只看存在触发器执行异常（失败待重试/彻底失败）的流程实例")
    private Boolean triggerError;

    @Schema(description = "是否只看超时实例（已超时终止，或审批中且已超过期望完成时间）")
    private Boolean timeout;

}

