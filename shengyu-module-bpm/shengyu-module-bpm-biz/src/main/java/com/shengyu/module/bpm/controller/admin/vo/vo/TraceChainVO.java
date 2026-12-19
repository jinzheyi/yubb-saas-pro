package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.ArrayList;
import java.util.List;

/**
 * 按 traceId 串联的链路日志：审计日志（人工干预 / 超时自动处理 / 钩子）+ 触发器执行日志
 */
@Data
public class TraceChainVO {

    @Schema(description = "链路追踪ID")
    private String traceId;

    @Schema(description = "涉及的流程实例ID（去重）")
    private List<Long> instanceIds = new ArrayList<>();

    @Schema(description = "涉及的任务ID（去重）")
    private List<Long> taskIds = new ArrayList<>();

    @Schema(description = "审计日志（按时间倒序）")
    private List<BpmAuditLog> auditLogs = new ArrayList<>();

    @Schema(description = "触发器执行日志（按时间倒序）")
    private List<BpmTriggerLog> triggerLogs = new ArrayList<>();
}
