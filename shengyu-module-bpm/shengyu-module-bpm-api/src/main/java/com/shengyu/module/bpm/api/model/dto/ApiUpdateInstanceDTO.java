package com.shengyu.module.bpm.api.model.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 修改流程扩展业务信息dto
 * @author 圣钰科技
 * @date: 2025/8/14 13:54
 **/
@Getter
@Setter
public class ApiUpdateInstanceDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

}

