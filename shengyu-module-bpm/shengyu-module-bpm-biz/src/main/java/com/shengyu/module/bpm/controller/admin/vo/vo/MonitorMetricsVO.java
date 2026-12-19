package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Data
public class MonitorMetricsVO {

    @Schema(description = "运行中实例数（审批中）")
    private Long runningCount = 0L;

    @Schema(description = "审批中且已超过期望完成时间的在途逾期实例数")
    private Long runningOverdueCount = 0L;

    @Schema(description = "已超时结束的实例数（instance_state=4）")
    private Long timeoutClosedCount = 0L;

    @Schema(description = "已超时或即将超时实例数（在途逾期 + 超时结束）")
    private Long timeoutCount = 0L;

    @Schema(description = "触发器异常/待重试实例数（按 instance_id 去重）")
    private Long triggerErrorCount = 0L;

    @Schema(description = "触发器执行总数（成功 + 失败待重试 + 彻底失败）")
    private Long triggerTotalCount = 0L;

    @Schema(description = "触发器执行成功数")
    private Long triggerSuccessCount = 0L;

    @Schema(description = "触发器成功率（%，保留 1 位小数；无执行记录时为 100）")
    private Double triggerSuccessRate = 100.0;

    @Schema(description = "彻底失败（死信）的触发器日志数")
    private Long triggerDeadLetterCount = 0L;

    @Schema(description = "已完成实例数")
    private Long completedCount = 0L;

    @Schema(description = "平均审批耗时（分钟，保留 1 位小数）")
    private Double avgDurationMinutes = 0.0;

    @Schema(description = "自动通过任务数（自动通过 task_type=30 或自动完成 task_state=8）")
    private Long autoPassCount = 0L;

    @Schema(description = "已办结审批任务数（审批/主办任务完成、拒绝、超时、终止、自动通过、自动拒绝）")
    private Long handledTaskCount = 0L;

    @Schema(description = "自动通过率（%，保留 1 位小数；无已办结审批任务时为 0）")
    private Double autoPassRate = 0.0;

    @Schema(description = "指标统计时间")
    private java.util.Date generatedAt;
}
