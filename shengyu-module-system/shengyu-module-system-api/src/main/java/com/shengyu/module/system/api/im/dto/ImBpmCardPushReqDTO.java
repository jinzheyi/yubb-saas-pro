package com.shengyu.module.system.api.im.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;
import java.util.Map;

/**
 * 办公助手服务号 BPM 交互卡片推送请求 DTO
 *
 * @author 圣钰科技
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ImBpmCardPushReqDTO {

    /**
     * 目标接收人用户 ID 列表
     */
    private List<Long> targetUserIds;

    /**
     * 卡片类型：BPM_APPROVAL_CARD / BPM_NOTICE_CARD / BPM_SHARE_CARD
     */
    private String cardType;

    /**
     * 流程实例 ID
     */
    private Long instanceId;

    /**
     * 当前任务 ID（待办卡片必填）
     */
    private Long taskId;

    /**
     * 流程名称
     */
    private String processName;

    /**
     * 审批单标题
     */
    private String title;

    /**
     * 发起人姓名
     */
    private String applicantName;

    /**
     * 当前审批节点名称
     */
    private String nodeName;

    /**
     * 是否加急
     */
    private Boolean urgent;

    /**
     * 关键字段摘要（最多 4 项，每项含 label / value）
     */
    private List<Map<String, String>> fields;

    /**
     * 卡片状态：PENDING / APPROVED / REJECTED / REFUSED / REVOKED / PROCESSED_BY_OTHER / CC / URGE
     */
    private String cardState;

    /**
     * 卡片状态展示文案
     */
    private String cardStateText;

    /**
     * 是否允许在聊天窗内快捷同意/拒绝
     */
    private Boolean allowQuickApprove;

    /**
     * 当前节点是否挂载同意前必填子表单
     */
    private Boolean hasRequiredSubForm;

    /**
     * 主表单是否存在可编辑必填字段
     */
    private Boolean hasRequiredEditableField;

    /**
     * 任务超时截止时间字符串
     */
    private String expireTime;

    /**
     * 会话列表预览摘要文案
     */
    private String summaryPreview;

    /**
     * 备注/说明（抄送附言、催办说明、审批结果说明等）
     */
    private String remark;

}
