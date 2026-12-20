package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务DTO
 *
 * @author 圣钰科技
 * @since 2023-12-12
 */
@Getter
@Setter
public class ProcessTaskDTO {

    @Schema(description = "流程模型ID")
    private Long processId;

    @Schema(description = "流程名称")
    private String processName;

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "流程实例状态-1，暂存待0，审批中 1，审批通过 2，审批拒绝 3，撤销审批 4，超时结束 5，强制终止")
    private Integer instanceState;

    @Schema(description = "发起人ID")
    private String createId;

    @Schema(description = "创建人?")
    private String createBy;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "开始时")
    private Date beginTime;

    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    @Schema(description = "结束时间")
    private Date endTime;

    @Schema(description = "模型key列表")
    private List<String> businessKeyList;

    @Schema(description = "流程分类ID（含子分类）")
    private Long processCategoryId;

    @Schema(description = "按分类解析出的流程ID列表（服务端内部使用）")
    private List<Long> processIdList;

    @Schema(description = "是否只看超时实例/任务")
    private Boolean timeout;

    @Schema(description = "是否只看触发器异常实例/任务")
    private Boolean triggerError;

    /** 当前用户角色ID列表（服务端内部用于 actor_type=1 精确匹配） */
    private List<String> userRoleIdList;

    /** 当前用户部门ID（服务端内部用于 actor_type=2 精确匹配） */
    private String userDeptId;

    public String getUserId() {
        return createId;
    }
}

