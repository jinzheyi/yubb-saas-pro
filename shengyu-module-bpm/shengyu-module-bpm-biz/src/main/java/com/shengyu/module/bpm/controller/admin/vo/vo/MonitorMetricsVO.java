package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Data
public class MonitorMetricsVO {

    @Schema(description = "运行中实例数")
    private Long runningCount = 0L;

    @Schema(description = "已超时或即将超时实例数")
    private Long timeoutCount = 0L;

    @Schema(description = "触发器异常/待重试次数")
    private Long triggerErrorCount = 0L;

    @Schema(description = "已完成实例数")
    private Long completedCount = 0L;

    @Schema(description = "平均审批耗时（分钟）")
    private Long avgDurationMinutes = 0L;
}
