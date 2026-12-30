package com.shengyu.module.bpm.dal.dataobject;

import io.swagger.v3.oas.annotations.media.Schema;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.baomidou.mybatisplus.extension.handlers.JacksonTypeHandler;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.shengyu.framework.bpm.common.enums.ApprovalActionType;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO;

import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程审批记录
 *
 * @author 圣钰科技
 * @since 2024-03-03
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName(value = "sy_bpm_process_approval", autoResultMap = true)
public class BpmProcessApproval extends BpmBaseDO {

    /**
     * 流程实例ID
     */
    private Long instanceId;

    /**
     * 流程任务ID
     */
    private Long taskId;

    /**
     * 任务名称
     */
    private String taskName;

    /**
     * 任务 key 唯一标识
     */
    private String taskKey;

    @Schema(description = "审批动作编码，权威枚举见 shengyu-core ApprovalActionType")
    private Integer type;

    /**
     * 操作 json 内容
     */
    @TableField(typeHandler = JacksonTypeHandler.class)
    private BpmApprovalContentDTO content;

    /**
     * 附件 json 内容
     */
    private String attachments;

    /**
     * 审批动作唯一英文标识（服务端自描述输出，多端无需硬编码枚举表）
     */
    @JsonProperty(access = JsonProperty.Access.READ_ONLY)
    public String getTypeKey() {
        return ApprovalActionType.keyOf(this.type);
    }

    /**
     * 审批动作标准中文名称（服务端自描述输出，多端直接渲染）
     */
    @JsonProperty(access = JsonProperty.Access.READ_ONLY)
    public String getTypeName() {
        return ApprovalActionType.labelOf(this.type);
    }

    /**
     * 审批动作语义色板（primary / success / danger / warning / info）
     */
    @JsonProperty(access = JsonProperty.Access.READ_ONLY)
    public String getTypeTone() {
        return ApprovalActionType.toneOf(this.type);
    }

}

