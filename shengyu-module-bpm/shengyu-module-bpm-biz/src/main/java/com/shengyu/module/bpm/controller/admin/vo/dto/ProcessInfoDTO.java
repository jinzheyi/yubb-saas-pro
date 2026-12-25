package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程审批 DTO
 */
@Getter
@Setter
public class ProcessInfoDTO {

    @Schema(description = "流程实例ID")
    @NotNull
    @PositiveOrZero
    private Long instanceId;

    /**
     * 远程调用无法显示oa流程链接
     */
    private boolean oaShow = true;

    @Schema(description = "是否是监控业务， 默认否")
    private boolean monitor = false;

}
