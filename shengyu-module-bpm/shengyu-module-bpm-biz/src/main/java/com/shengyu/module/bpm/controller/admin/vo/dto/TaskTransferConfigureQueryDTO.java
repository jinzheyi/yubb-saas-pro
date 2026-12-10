package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程转办配置 分页查询DTO
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Getter
@Setter
public class TaskTransferConfigureQueryDTO {

    @Schema(description = "用户ID")
    private String userId;

    @Schema(description = "转办人ID")
    private String transferId;

    @Schema(description = "是否启用（1=启用 0=禁用）")
    private Integer enable;

}
