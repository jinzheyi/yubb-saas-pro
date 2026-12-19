package com.shengyu.module.system.api.ai;

import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;

/**
 * AI 模型配置与调用 API。
 *
 * <p>业务系统在「系统管理 - AI 模型配置」中维护外接大模型（OpenAI 兼容接口）配置，
 * 其他模块（如 BPM 的 AI 审单）通过本 API 调用模型，无需直接依赖 system-biz 实现。</p>
 *
 * @author 圣钰科技
 */
public interface AiModelApi {

    /**
     * 当前租户是否已配置并启用可用的大模型。
     */
    boolean isAvailable();

    /**
     * 调用当前租户启用的大模型进行对话补全。
     *
     * @param request 对话请求
     * @return 对话响应（失败时 success=false，不抛异常）
     */
    AiChatRespDTO chat(AiChatReqDTO request);
}
