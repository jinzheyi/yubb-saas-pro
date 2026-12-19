package com.shengyu.module.system.api.ai.dto;

import lombok.Data;

import java.io.Serializable;

/**
 * AI 对话响应 DTO
 */
@Data
public class AiChatRespDTO implements Serializable {

    private static final long serialVersionUID = 1L;

    /** 模型返回内容 */
    private String content;

    /** 实际使用的模型 */
    private String model;

    /** 输入 token 数 */
    private Long promptTokens;

    /** 输出 token 数 */
    private Long completionTokens;

    /** 总耗时（毫秒） */
    private Long totalTimeMs;

    /** 是否成功 */
    private Boolean success;

    /** 失败原因 */
    private String errorMessage;

    public static AiChatRespDTO failure(String errorMessage) {
        AiChatRespDTO dto = new AiChatRespDTO();
        dto.setSuccess(false);
        dto.setErrorMessage(errorMessage);
        return dto;
    }
}
