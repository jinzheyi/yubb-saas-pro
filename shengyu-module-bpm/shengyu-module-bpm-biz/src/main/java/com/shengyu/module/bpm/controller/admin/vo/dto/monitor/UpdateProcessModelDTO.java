package com.shengyu.module.bpm.controller.admin.vo.dto.monitor;

import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 修改流程模型配置dto
 * @author 圣钰科技
 * @date: 2026/01/12 10:00
 **/
@Getter
@Setter
public class UpdateProcessModelDTO {

    @Schema(description = "流程实例ID")
    @NotNull(message = "流程实例ID不能为空")
    private Long instanceId;

    @Schema(description = "流程模型定义JSON内容")
    @NotBlank
    private String modelContent;

    @Schema(description = "流程定义配置")
    @NotNull(message = "流程定义配置不能为空")
    private BpmProcessSetting processSetting;

}

