package com.shengyu.module.system.controller.admin.ai.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

@Schema(description = "管理后台 - AI 模型配置保存 Request VO")
@Data
public class AiModelConfigSaveReqVO {

    @Schema(description = "编号（为空新增，否则修改）")
    private Long id;

    @Schema(description = "配置名称", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "配置名称不能为空")
    @Size(max = 100, message = "配置名称不能超过 100 个字符")
    private String name;

    @Schema(description = "提供方标识，默认 openai_compatible")
    private String provider;

    @Schema(description = "接口地址，如 https://api.deepseek.com/v1", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "接口地址不能为空")
    @Size(max = 500, message = "接口地址不能超过 500 个字符")
    private String baseUrl;

    @Schema(description = "API Key（修改时留空表示保持原值）")
    @Size(max = 500, message = "API Key 不能超过 500 个字符")
    private String apiKey;

    @Schema(description = "模型名称，如 deepseek-chat", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "模型名称不能为空")
    @Size(max = 100, message = "模型名称不能超过 100 个字符")
    private String model;

    @Schema(description = "采样温度 0~2")
    @Min(value = 0, message = "温度不能小于 0")
    @Max(value = 2, message = "温度不能大于 2")
    private Double temperature;

    @Schema(description = "最大输出 token")
    @Min(value = 1, message = "最大输出 token 不能小于 1")
    @Max(value = 8192, message = "最大输出 token 不能大于 8192")
    private Integer maxTokens;

    @Schema(description = "超时时间（秒）")
    @Min(value = 1, message = "超时时间不能小于 1 秒")
    @Max(value = 120, message = "超时时间不能大于 120 秒")
    private Integer timeoutSeconds;

    @Schema(description = "是否启用")
    private Boolean enabled;

    @Schema(description = "自定义系统提示词")
    @Size(max = 4000, message = "系统提示词不能超过 4000 个字符")
    private String systemPrompt;

    @Schema(description = "备注")
    @Size(max = 500, message = "备注不能超过 500 个字符")
    private String remark;
}
