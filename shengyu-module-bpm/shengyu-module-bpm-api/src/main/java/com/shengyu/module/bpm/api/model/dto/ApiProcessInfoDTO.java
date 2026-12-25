package com.shengyu.module.bpm.api.model.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.media.Schema;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * 流程审批 DTO
 */
@Data
@Schema(description = "查询流程参数")
public class ApiProcessInfoDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

}
