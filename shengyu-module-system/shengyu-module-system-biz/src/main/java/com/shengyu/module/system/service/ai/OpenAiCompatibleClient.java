package com.shengyu.module.system.service.ai;

import cn.hutool.core.io.IoUtil;
import cn.hutool.core.util.StrUtil;
import com.fasterxml.jackson.databind.JsonNode;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;

import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.SocketTimeoutException;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * OpenAI 兼容大模型 HTTP 客户端（Chat Completions）。
 *
 * <p>支持 DeepSeek、通义千问兼容模式、Moonshot、OpenAI、Ollama 等提供
 * {@code POST {baseUrl}/chat/completions} 的模型服务。API Key 可为空（如本地 Ollama）。</p>
 *
 * @author 圣钰科技
 */
public final class OpenAiCompatibleClient {

    private OpenAiCompatibleClient() {
    }

    public static AiChatRespDTO chat(AiModelConfigDO config, AiChatReqDTO request) {
        if (config == null) {
            return AiChatRespDTO.failure("未配置 AI 模型");
        }
        String endpoint = resolveEndpoint(config.getBaseUrl());
        if (endpoint == null) {
            return AiChatRespDTO.failure("AI 模型接口地址非法，仅支持 http/https");
        }
        if (StrUtil.isBlank(request.getUserPrompt())) {
            return AiChatRespDTO.failure("提示词不能为空");
        }
        int timeoutSeconds = request.getTimeoutSeconds() != null && request.getTimeoutSeconds() > 0
                ? request.getTimeoutSeconds()
                : (config.getTimeoutSeconds() != null && config.getTimeoutSeconds() > 0 ? config.getTimeoutSeconds() : 30);
        double temperature = request.getTemperature() != null ? request.getTemperature()
                : (config.getTemperature() != null ? config.getTemperature() : 0.2D);
        int maxTokens = request.getMaxTokens() != null && request.getMaxTokens() > 0
                ? request.getMaxTokens()
                : (config.getMaxTokens() != null && config.getMaxTokens() > 0 ? config.getMaxTokens() : 1024);

        Map<String, Object> body = new HashMap<>();
        body.put("model", config.getModel());
        body.put("temperature", temperature);
        body.put("max_tokens", maxTokens);
        body.put("stream", false);
        List<Map<String, String>> messages = new ArrayList<>();
        if (StrUtil.isNotBlank(request.getSystemPrompt())) {
            Map<String, String> systemMessage = new HashMap<>();
            systemMessage.put("role", "system");
            systemMessage.put("content", request.getSystemPrompt());
            messages.add(systemMessage);
        }
        Map<String, String> userMessage = new HashMap<>();
        userMessage.put("role", "user");
        userMessage.put("content", request.getUserPrompt());
        messages.add(userMessage);
        body.put("messages", messages);

        long start = System.currentTimeMillis();
        HttpURLConnection connection = null;
        try {
            connection = (HttpURLConnection) new URL(endpoint).openConnection();
            connection.setRequestMethod("POST");
            connection.setConnectTimeout(timeoutSeconds * 1000);
            connection.setReadTimeout(timeoutSeconds * 1000);
            connection.setDoOutput(true);
            connection.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
            if (StrUtil.isNotBlank(config.getApiKey())) {
                connection.setRequestProperty("Authorization", "Bearer " + config.getApiKey().trim());
            }
            byte[] payload = JsonUtils.toJsonString(body).getBytes(StandardCharsets.UTF_8);
            try (OutputStream os = connection.getOutputStream()) {
                os.write(payload);
                os.flush();
            }
            int code = connection.getResponseCode();
            String responseBody = readBody(connection, code);
            long cost = System.currentTimeMillis() - start;
            return parseResponse(code, responseBody, config.getModel(), cost);
        } catch (SocketTimeoutException e) {
            return AiChatRespDTO.failure("AI 模型调用超时（" + timeoutSeconds + " 秒）");
        } catch (Exception e) {
            return AiChatRespDTO.failure("AI 模型调用失败: " + e.getMessage());
        } finally {
            if (connection != null) {
                connection.disconnect();
            }
        }
    }

    private static String readBody(HttpURLConnection connection, int code) throws Exception {
        if (code >= 200 && code < 300) {
            if (connection.getInputStream() == null) {
                return "";
            }
            return IoUtil.read(connection.getInputStream(), StandardCharsets.UTF_8);
        }
        if (connection.getErrorStream() == null) {
            return "";
        }
        return IoUtil.read(connection.getErrorStream(), StandardCharsets.UTF_8);
    }

    private static AiChatRespDTO parseResponse(int code, String responseBody, String configuredModel, long cost) {
        JsonNode root = null;
        if (StrUtil.isNotBlank(responseBody)) {
            try {
                root = JsonUtils.parseTree(responseBody);
            } catch (Exception ignored) {
                // 非 JSON 响应，按 HTTP 错误处理
            }
        }
        if (code < 200 || code >= 300) {
            String error = "";
            if (root != null) {
                error = root.path("error").path("message").asText("");
                if (StrUtil.isBlank(error)) {
                    error = root.path("message").asText("");
                }
            }
            if (StrUtil.isBlank(error)) {
                error = StrUtil.maxLength(responseBody, 200);
            }
            return AiChatRespDTO.failure("AI 模型接口返回 HTTP " + code + (StrUtil.isBlank(error) ? "" : ": " + error));
        }
        if (root == null) {
            return AiChatRespDTO.failure("AI 模型返回内容无法解析为 JSON");
        }
        JsonNode choice = root.path("choices").path(0);
        String content = choice.path("message").path("content").asText(null);
        if (StrUtil.isBlank(content)) {
            content = choice.path("text").asText(null);
        }
        if (StrUtil.isBlank(content)) {
            return AiChatRespDTO.failure("AI 模型未返回内容");
        }
        AiChatRespDTO result = new AiChatRespDTO();
        result.setSuccess(true);
        result.setContent(content);
        result.setModel(StrUtil.blankToDefault(root.path("model").asText(null), configuredModel));
        result.setTotalTimeMs(cost);
        JsonNode usage = root.path("usage");
        if (usage.isObject()) {
            result.setPromptTokens(usage.path("prompt_tokens").asLong(0L));
            result.setCompletionTokens(usage.path("completion_tokens").asLong(0L));
        }
        return result;
    }

    /**
     * 规范化对话补全地址：支持 baseUrl 直接填写到 /chat/completions，或填写到 /v1。
     */
    static String resolveEndpoint(String baseUrl) {
        if (StrUtil.isBlank(baseUrl)) {
            return null;
        }
        String url = baseUrl.trim();
        if (!url.startsWith("http://") && !url.startsWith("https://")) {
            return null;
        }
        while (url.endsWith("/")) {
            url = url.substring(0, url.length() - 1);
        }
        if (url.endsWith("/chat/completions")) {
            return url;
        }
        return url + "/chat/completions";
    }
}
