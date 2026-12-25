package com.shengyu.module.bpm.api.model.dto;

import com.shengyu.framework.bpm.common.dto.FlowAssignee;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Map;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 动、修改流程分配处理人员dto
 * @author 圣钰科技
 * @date: 2025/8/14 13:54
 **/
@Getter
@Setter
public class ApiUpdateAssigneeDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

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
    @Schema(description = "动、分配处理人员、不用全改，按需调整")
    private Map<String, FlowAssignee> assigneeMap;

}

