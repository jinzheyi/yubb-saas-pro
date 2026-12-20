package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmProcessInstanceDTO {

    @Schema(description = "流程分类ID")
    protected Long processCategoryId;

    @Schema(description = "已经完成（默认否）")
    protected Boolean completed;

    @Schema(description = "流程定义名称")
    protected String processName;

    @Schema(description = "模型key列表")
    private List<String> businessKeyList;

    @Schema(description = "当前所在在节点名")
    protected String currentNodeName;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "流程实例状态-1，暂存待办0，审批中 1，审批通过 2，审批拒绝3，撤回审批 4，超时结束5，强制终止")
    private Integer instanceState;

    @Schema(description = "发起人ID")
    private String createId;

    @Schema(description = "创建人")
    private String createBy;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "开始时间")
    private Date beginTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "业务流程类型 1:我的申请 2:我的待办 3:我的已办 4:我收到的")
    private Integer businessFlowType;

    /**
     * 存放待审批的接收人数
     */
    private List<String> flwTaskActorIdList;

    /** 当前用户角色ID列表（服务端内部用于 actor_type=1 精确匹配） */
    private List<String> userRoleIdList;

    /** 当前用户部门ID（服务端内部用于 actor_type=2 精确匹配） */
    private String userDeptId;

}

