package com.shengyu.module.bpm.api.model.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.common.dto.FlowAssignee;
import io.swagger.v3.oas.annotations.media.Schema;

import java.util.HashMap;
import java.util.Map;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * @description: 流程启动参数dto
 * @author 圣钰科技
 * @date: 2025/6/10 14:33
 **/
@Data
@Schema(description = "流程启动参数")
public class ApiProcessStartDTO {

    @Schema(description = "暂存草稿 true false")
    @NotNull(message = "是否暂存草稿不能为空")
    private boolean saveAsDraft;

    @Schema(description = "流程名称")
    @NotEmpty(message = "流程名称不能为空")
    private String processName;

    @Schema(description = "业务主键ID")
    private String businessId;

    @Schema(description = "业务系统appId")
    private String businessAppId;

    @Schema(description = "流程表单JSON内容")
    @NotEmpty(message = "流程表单JSON内容不能为空")
    private String processForm;

    @Schema(description = "流程业务模型KEY")
    @NotEmpty(message = "流程业务模型KEY不能为空")
    private String businessKey;

    @Schema(description = "发起流程用户编号")
    @NotEmpty(message = "发起流程用户编号不能为空")
    private String userId;

    @Schema(description = "发起流程用户昵称")
    private String realName;

    /**
     * 动、分配处理人如果有需求可以自定义
     * 举例
     * Map<String, FlowAssignee> = new HashMap<>();
     * String:  节点KEY
     * FlowAssignee {@link FlowAssignee}: 动、分配处理人
     * {@link FlowAssignee#getType()} 前端 1 用户 3 角色 转为后台对应0，用1，角色、这里传递的话跟前端结构保持一致使1 用户 3 角色
     * {@link FlowAssignee#getAssigneeList()} 动、处理人员列  如果是传递的角色类型，则对应角色信息。否则为用户信息
     *
     * 代码例子：设置节点审批人
     *         Map<String, FlowAssignee> assigneeMap = new HashMap<>();
     *         FlowAssignee assignee = new FlowAssignee();
     *         assignee.setType(ActorType.user.getValue());
     *         List<NodeAssignee> assigneeList = new ArrayList<>();
     *         assigneeList.add(NodeAssignee.ofBpmCreator(FlowUser.of("c3adacc1-163c-4ad5-8fa7-72972ae7d5ae", "陈东)));
     *         assignee.setAssigneeList(assigneeList);
     *         assigneeMap.put("flk1754902323130", assignee);
     *         dto.setAssigneeMap(assigneeMap);
     */
    @Schema(description = "动、分配处理人如果有需求可以自定义")
    private Map<String, FlowAssignee> assigneeMap = new HashMap<>();

}

