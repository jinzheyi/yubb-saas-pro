package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Data
public class MonitorTrendVO {

    @Schema(description = "日期（yyyy-MM-dd）")
    private String date;

    @Schema(description = "当日新发起实例数")
    private Long startedCount = 0L;

    @Schema(description = "当日办结（审批通过）实例数")
    private Long completedCount = 0L;

    @Schema(description = "当日拒绝实例数")
    private Long rejectedCount = 0L;

    @Schema(description = "当日超时结束实例数")
    private Long timeoutCount = 0L;
}
