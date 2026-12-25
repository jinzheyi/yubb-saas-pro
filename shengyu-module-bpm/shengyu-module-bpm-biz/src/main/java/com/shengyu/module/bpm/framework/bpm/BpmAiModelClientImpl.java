package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.bpm.core.ai.BpmAiChatRequest;
import com.shengyu.framework.bpm.core.ai.BpmAiChatResponse;
import com.shengyu.framework.bpm.core.ai.BpmAiModelClient;
import com.shengyu.module.system.api.ai.AiModelApi;
import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;

/**
 * 业务侧 AI 模型客户端实现：把 core 的 AI 审单 SPI 适配到系统管理的「AI 模型配置」。
 *
 * <p>模型配置（地址、密钥、模型名称）维护在系统管理独立入口，流程引擎侧不感知具体模型厂商。</p>
 */
@Component
public class BpmAiModelClientImpl implements BpmAiModelClient {

    @Resource
    private AiModelApi aiModelApi;

    @Override
    public BpmAiChatResponse chat(BpmAiChatRequest request) {
        if (request == null) {
            return BpmAiChatResponse.failure("AI 请求不能为空");
        }
        AiChatReqDTO reqDTO = new AiChatReqDTO();
        reqDTO.setSystemPrompt(request.getSystemPrompt());
        reqDTO.setUserPrompt(request.getUserPrompt());
        reqDTO.setTemperature(request.getTemperature());
        reqDTO.setMaxTokens(request.getMaxTokens());
        reqDTO.setTimeoutSeconds(request.getTimeoutSeconds());
        AiChatRespDTO respDTO = aiModelApi.chat(reqDTO);
        if (respDTO == null) {
            return BpmAiChatResponse.failure("AI 模型服务未返回结果");
        }
        if (!Boolean.TRUE.equals(respDTO.getSuccess())) {
            return BpmAiChatResponse.failure(StrUtil.blankToDefault(respDTO.getErrorMessage(), "AI 模型调用失败"));
        }
        return BpmAiChatResponse.builder()
                .content(respDTO.getContent())
                .model(respDTO.getModel())
                .promptTokens(respDTO.getPromptTokens())
                .completionTokens(respDTO.getCompletionTokens())
                .totalTimeMs(respDTO.getTotalTimeMs())
                .success(true)
                .build();
    }

    @Override
    public boolean isAvailable() {
        return aiModelApi != null && aiModelApi.isAvailable();
    }
}
