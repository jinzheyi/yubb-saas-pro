package com.shengyu.module.bpm.api.model.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * 流程审批 DTO
 */
@Data
@Schema(description = "查询流程参数")
public class ApiProcessListDTO {

    @Schema(description = "流程实例ID数组")
    @NotEmpty(message = "流程实例ID数组不能为空")
    private List<Long> instanceIdList;

}
