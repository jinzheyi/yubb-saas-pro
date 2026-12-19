package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.Date;

/**
 * 待执行的定时/延迟节点任务
 *
 * @author 圣钰科技
 */
@Data
public class BpmPendingTimerTaskVO {

    @Schema(description = "任务ID")
    private Long taskId;

    @Schema(description = "任务名称")
    private String taskName;

    @Schema(description = "任务节点Key")
    private String taskKey;

    @Schema(description = "预计执行时间")
    private Date expireTime;

}
