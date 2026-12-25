package com.shengyu.module.bpm.api.model.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import com.shengyu.framework.bpm.common.dto.FlowUser;
import com.shengyu.framework.bpm.common.dto.FlowAssignee;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import java.util.Map;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务审批 DTO
 *
 * @author 圣钰科技
 * @since 2024-03-04
 */
@Getter
@Setter
public class ApiTaskApprovalDTO {

    @Schema(description = "流程任务ID")
    @NotNull
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "流程表单JSON内容")
    private String processForm;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    @Schema(description = "终止流程")
    private boolean termination;

    /**
     * 动、分配处理人
     * 示例：设置节点审批人
     *         Map<String, FlowAssignee> assigneeMap = new HashMap<>();
     *         FlowAssignee assignee = new FlowAssignee();
     *         assignee.setType(ActorType.user.getValue());
     *         List<NodeAssignee> assigneeList = new ArrayList<>();
     *         assigneeList.add(NodeAssignee.ofBpmCreator(FlowUser.of("c3adacc1-163c-4ad5-8fa7-72972ae7d5ae", "陈东)));
     *         assignee.setAssigneeList(assigneeList);
     *         assigneeMap.put("flk1754902381649", assignee);
     *         dto.setAssigneeMap(assigneeMap);
     */
    @Schema(description = "动态分配处理人")
    private Map<String, FlowAssignee> assigneeMap;

    @Schema(description = "驳回流程节点Key")
    private String nodeKey;

    @Schema(description = "执行参数")
    private Map<String, Object> args;

    @Schema(description = "操作者、如果传递了这个参数会取传阅的，主要为了兼容外部系统调用的判断")
    private FlowUser flowUser;

}

