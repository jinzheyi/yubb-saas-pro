package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.model.DynamicAssignee;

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
public class TaskApprovalDTO {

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

    @Schema(description = "动态分配处理人")
    private Map<String, DynamicAssignee> assigneeMap;

    @Schema(description = "驳回流程节点Key")
    private String nodeKey;

    @Schema(description = "执行参数")
    private Map<String, Object> args;

    @Schema(description = "操作者（仅限服务端内部/OpenAPI 注入，禁止客户端 HTTP JSON 伪造）", hidden = true)
    @com.fasterxml.jackson.annotation.JsonIgnore
    private BpmCreator bpmCreator;

    @Schema(description = "是否重新提交")
    private boolean resubmit = false;

    @Schema(description = "操作人员自定义驳回策略配置值。当 rejectStart=3 时，前端传递此参数：1-继续往下执行，2-回到上一个节点")
    private Integer customRejectStart;

    @Schema(description = "节点附加子表单填报数据 JSON（包含结构与值快照）")
    private String nodeSubFormData;

    @Schema(description = "审批手写签名/签章图片 URL")
    private String signatureUrl;

}

