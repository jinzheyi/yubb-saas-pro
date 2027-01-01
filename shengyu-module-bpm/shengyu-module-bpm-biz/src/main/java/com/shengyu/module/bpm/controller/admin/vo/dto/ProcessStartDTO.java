package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.core.model.DynamicAssignee;

import java.util.Map;
import jakarta.validation.constraints.NotEmpty;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程发起 DTO
 *
 * @author 圣钰科技
 * @since 2023-12-12
 */
@Getter
@Setter
public class ProcessStartDTO {

    @Schema(description = "流程模型ID")
    private Long processId;

    @Schema(description = "草稿/既有流程实例ID（编辑草稿或草稿发起时传入，避免重复建单）")
    private Long instanceId;

    @Schema(description = "流程名称")
    private String processName;

    @Schema(description = "业务主键ID")
    private String businessId;

    @Schema(description = "业务系统appId")
    private String businessAppId;

    @Schema(description = "暂存草稿 true false ")
    private boolean saveAsDraft;

    @Schema(description = "流程表单JSON内容")
    @NotEmpty(message = "流程表单JSON内容不能为空")
    private String processForm;

    @Schema(description = "业务KEY")
    private String businessKey;

    @Schema(description = "动态分配处理人")
    private Map<String, DynamicAssignee> assigneeMap;

    @Schema(description = "流程标题（为空时默认使用流程名称）")
    private String title;

    @Schema(description = "是否加急")
    private Boolean urgent;

}

