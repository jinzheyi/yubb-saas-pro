package com.shengyu.module.system.controller.admin.ai.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.time.LocalDateTime;

@Schema(description = "管理后台 - AI 模型配置 Response VO")
@Data
public class AiModelConfigRespVO {

    @Schema(description = "编号")
    private Long id;

    @Schema(description = "配置名称")
    private String name;

    @Schema(description = "提供方标识")
    private String provider;

    @Schema(description = "接口地址")
    private String baseUrl;

    @Schema(description = "API Key（已脱敏）")
    private String apiKey;

    @Schema(description = "是否已配置 API Key")
    private Boolean apiKeyConfigured;

    @Schema(description = "模型名称")
    private String model;

    @Schema(description = "采样温度")
    private Double temperature;

    @Schema(description = "最大输出 token")
    private Integer maxTokens;

    @Schema(description = "超时时间（秒）")
    private Integer timeoutSeconds;

    @Schema(description = "是否启用")
    private Boolean enabled;

    @Schema(description = "自定义系统提示词")
    private String systemPrompt;

    @Schema(description = "备注")
    private String remark;

    @Schema(description = "创建时间")
    private LocalDateTime createTime;
}
