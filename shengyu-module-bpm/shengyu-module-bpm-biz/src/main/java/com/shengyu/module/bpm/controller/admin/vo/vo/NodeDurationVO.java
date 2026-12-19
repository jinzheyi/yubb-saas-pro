package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Data
public class NodeDurationVO {

    @Schema(description = "节点 Key")
    private String nodeKey;

    @Schema(description = "节点名称")
    private String nodeName;

    @Schema(description = "已办结任务数")
    private Long taskCount = 0L;

    @Schema(description = "平均处理耗时（分钟，保留 1 位小数）")
    private Double avgDurationMinutes = 0.0;

    @Schema(description = "最大处理耗时（分钟，保留 1 位小数）")
    private Double maxDurationMinutes = 0.0;

    @Schema(description = "最小处理耗时（分钟，保留 1 位小数）")
    private Double minDurationMinutes = 0.0;
}
