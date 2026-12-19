package com.shengyu.module.system.controller.admin.ai.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Schema(description = "管理后台 - AI 模型连接测试 Response VO")
@Data
public class AiModelConfigTestRespVO {

    @Schema(description = "是否成功")
    private Boolean success;

    @Schema(description = "提示信息")
    private String message;

    @Schema(description = "模型返回内容")
    private String content;

    @Schema(description = "实际使用的模型")
    private String model;

    @Schema(description = "耗时（毫秒）")
    private Long totalTimeMs;
}
