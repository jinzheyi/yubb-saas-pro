package com.shengyu.module.system.api.ai;

import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;
import com.shengyu.module.system.service.ai.AiModelConfigService;
import com.shengyu.module.system.service.ai.OpenAiCompatibleClient;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;

/**
 * AI 模型 API 实现：读取租户启用的模型配置并调用外接大模型
 */
@Service
public class AiModelApiImpl implements AiModelApi {

    @Resource
    private AiModelConfigService aiModelConfigService;

    @Override
    public boolean isAvailable() {
        return aiModelConfigService.getEnabledConfig() != null;
    }

    @Override
    public AiChatRespDTO chat(AiChatReqDTO request) {
        if (request == null) {
            return AiChatRespDTO.failure("AI 对话请求不能为空");
        }
        AiModelConfigDO config = aiModelConfigService.getEnabledConfig();
        if (config == null) {
            return AiChatRespDTO.failure("未配置已启用的 AI 模型，请管理员在「系统管理 - AI 模型配置」中维护");
        }
        return OpenAiCompatibleClient.chat(config, request);
    }
}
