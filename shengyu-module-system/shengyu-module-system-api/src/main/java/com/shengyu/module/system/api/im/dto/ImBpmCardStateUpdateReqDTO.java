package com.shengyu.module.system.api.im.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 办公助手服务号 BPM 交互卡片状态原位刷新请求 DTO
 *
 * @author 圣钰科技
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ImBpmCardStateUpdateReqDTO {

    /**
     * 目标任务 ID（按 taskId 精确刷新）
     */
    private Long taskId;

    /**
     * 流程实例 ID（撤销/终止等场景可按 instanceId 刷新全部待办卡片）
     */
    private Long instanceId;

    /**
     * 实际操作人用户 ID（用于或签区分：操作人显示 cardState，其余待办人显示 PROCESSED_BY_OTHER）
     */
    private Long actorUserId;

    /**
     * 实际操作人姓名
     */
    private String processedBy;

    /**
     * 处理时间字符串
     */
    private String processedTime;

    /**
     * 新卡片状态：APPROVED / REJECTED / REFUSED / REVOKED / TRANSFERRED / JUMPED
     */
    private String cardState;

    /**
     * 新状态展示文案：已同意 / 已驳回 / 已拒绝 / 已撤销 等
     */
    private String cardStateText;

    /**
     * 指定需要刷新角标/卡片的用户 ID 列表（可空；为空时自动扫描对应 taskId/instanceId 的全部已推送卡片）
     */
    private List<Long> affectedUserIds;

}
