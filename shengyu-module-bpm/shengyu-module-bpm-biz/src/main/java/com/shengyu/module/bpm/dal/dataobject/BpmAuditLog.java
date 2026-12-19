package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 运维干预审计日志 DO
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_audit_log")
public class BpmAuditLog extends BpmBaseDO {

    /**
     * 流程实例 ID
     */
    private Long instanceId;

    /**
     * 关联任务 ID
     */
    private Long taskId;

    /**
     * 干预动作类型（MONITOR_EDIT_FORM / MONITOR_EDIT_MODEL / MONITOR_JUMP / MONITOR_TRANSFER / MONITOR_TERMINATE / MONITOR_RESUME / MONITOR_DESTROY / MONITOR_REMOVE / MONITOR_CC）
     */
    private String actionType;

    /**
     * 操作人 ID
     */
    private String operatorId;

    /**
     * 操作人名称
     */
    private String operatorName;

    /**
     * 干预原因说明
     */
    private String reason;

    /**
     * 变更前数据快照 JSON
     */
    private String beforeJson;

    /**
     * 变更后数据快照 JSON
     */
    private String afterJson;

    /**
     * 触发来源类型：OPERATION-运维人工干预 / TIMEOUT_AUTO-超时自动处理 / HOOK-生命周期钩子与处理器 / ALERT-监控告警
     */
    private String hookType;

    /**
     * 链路追踪 ID（SkyWalking TraceId 或 BPM 生成的短 traceId），用于串联实例/任务/触发器/审计
     */
    private String traceId;
}
