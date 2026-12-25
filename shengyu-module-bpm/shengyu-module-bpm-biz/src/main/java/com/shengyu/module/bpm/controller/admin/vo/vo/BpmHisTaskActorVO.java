package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmHisTaskActorVO {

    @Schema(description = "任务ID")
    protected Long taskId;

    @Schema(description = "参与者ID")
    private String actorId;

    @Schema(description = "参与者")
    private String actorName;

    @Schema(description = "头像")
    private String avatar;

    @Schema(description = "权重")
    protected Integer weight;

}
