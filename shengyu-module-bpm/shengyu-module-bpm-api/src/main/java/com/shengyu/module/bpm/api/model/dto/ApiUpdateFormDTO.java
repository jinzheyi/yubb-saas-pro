package com.shengyu.module.bpm.api.model.dto;

import com.shengyu.framework.bpm.common.core.FormStructure;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 修改流程表单信息dto
 * @author 圣钰科技
 * @date: 2025/8/14 13:54
 **/
@Getter
@Setter
public class ApiUpdateFormDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

    /**
     * {@link FormStructure}
     * 先查询流程详情获取到流程表单信息，然后修改流程表单信息
     * processForm = JsonUtils.toJsonString(formStructure)
     */
    @Schema(description = "流程表单JSON内容")
    @NotBlank(message = "流程表单JSON内容不能为空")
    private String processForm;

    @Schema(description = "运维干预原因说明")
    private String reason;

}
