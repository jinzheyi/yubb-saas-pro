package com.shengyu.module.system.api.ai.dto;

import lombok.Data;

import java.io.Serializable;

/**
 * AI 对话请求 DTO
 */
@Data
public class AiChatReqDTO implements Serializable {

    private static final long serialVersionUID = 1L;

    /** 系统提示词 */
    private String systemPrompt;

    /** 用户提示词 */
    private String userPrompt;

    /** 采样温度（为空使用配置默认值） */
    private Double temperature;

    /** 最大输出 token（为空使用配置默认值） */
    private Integer maxTokens;

    /** 超时时间秒（为空使用配置默认值） */
    private Integer timeoutSeconds;
}
