package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.core.model.ModelHelper;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;

import java.util.Collections;
import java.util.List;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务加签 DTO
 *
 * @author 圣钰科技
 * @since 2024-03-08
 */
@Getter
@Setter
public class TaskAppendNodeDTO {

    @Schema(description = "流程任务ID")
    @NotNull
    @PositiveOrZero
    private Long taskId;

    @Schema(description = "用户ID")
    @NotNull
    @PositiveOrZero
    private Long userId;

    @Schema(description = "用户")
    @NotBlank
    private String username;

    @Schema(description = "加签类型 9，前加签 10，并加签 11，后加签")
    @NotNull
    @PositiveOrZero
    private Integer type;

    @Schema(description = "加签节点名称")
    @NotBlank
    private String nodeName;

    @Schema(description = "意见评论")
    private String content;

    @Schema(description = "附件数据。可以是图片、文档等相关数据")
    @Valid
    private List<FileArgs> fileArgs;

    /**
     * 构建加签节点
     */
    public NodeModel toNodeModel() {
        NodeModel nodeModel = new NodeModel();
        nodeModel.setNodeName(this.nodeName);
        nodeModel.setNodeKey(ModelHelper.generateNodeKey());
        nodeModel.setType(1);
        nodeModel.setSetType(1);
        NodeAssignee nodeAssignee = new NodeAssignee();
        nodeAssignee.setId(String.valueOf(this.userId));
        nodeAssignee.setName(this.username);
        nodeModel.setNodeAssigneeList(Collections.singletonList(nodeAssignee));
        return nodeModel;
    }
}

