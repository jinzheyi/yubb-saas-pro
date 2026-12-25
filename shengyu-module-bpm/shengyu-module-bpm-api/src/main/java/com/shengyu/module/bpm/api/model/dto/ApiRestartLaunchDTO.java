package com.shengyu.module.bpm.api.model.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.common.dto.FlowAssignee;

import java.util.List;
import java.util.Map;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 重新发起审批参数
 * @author 圣钰科技
 * @date: 2025/6/20 14:03
 **/
@Getter
@Setter
public class ApiRestartLaunchDTO {

    /**
     * 调用/admin-api/bpm/process-task/approval-info流程详情接口能拿到taskId任务id
     */
    @Schema(description = "流程任务ID")
    @NotNull(message = "流程任务ID不能为空")
    private Long taskId;

    @Schema(description = "流程表单JSON内容")
    @NotEmpty(message = "流程表单JSON内容不能为空")
    private String processForm;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    /**
     * 动、分配处理人如果有需求可以自定义
     * 举例
     * Map<String, FlowAssignee> = new HashMap<>();
     * String:  节点KEY
     * FlowAssignee {@link FlowAssignee}: 动、分配处理人
     * {@link FlowAssignee#getType()} 前端 1 用户 3 角色 转为后台对应0，用1，角色、这里传递的话跟前端结构保持一致使1 用户 3 角色
     * {@link FlowAssignee#getAssigneeList()} 动、处理人员列  如果是传递的角色类型，则对应角色信息。否则为用户信息
     */
    @Schema(description = "动态分配处理人")
    private Map<String, FlowAssignee> assigneeMap;

    @Schema(description = "发起流程用户编号")
    @NotEmpty(message = "发起流程用户编号不能为空")
    private String userId;

    @Schema(description = "发起流程用户昵称")
    private String realName;

}

