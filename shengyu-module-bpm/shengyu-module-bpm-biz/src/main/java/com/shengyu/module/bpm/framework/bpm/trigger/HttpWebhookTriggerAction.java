package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.http.HttpRequest;
import cn.hutool.http.HttpResponse;
import cn.hutool.http.HttpUtil;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.bpm.core.datasource.BpmHttpSecurityGuard;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

/**
 * 内置 HTTP Webhook 触发器动作
 */
@Slf4j
@Component
public class HttpWebhookTriggerAction implements BpmTriggerActionHandler {

    private static final int DEFAULT_TIMEOUT_MS = 5000;

    /**
     * 外呼域名白名单（逗号分隔，支持 *.example.com）；为空时默认禁止内网/回环/保留地址
     */
    @Value("${shengyu.bpm.security.http-allowed-domains:}")
    private String httpAllowedDomains;

    @Override
    public String getActionCode() {
        return "http_webhook";
    }

    @Override
    public String getActionName() {
        return "HTTP Webhook 接口回调";
    }

    @Override
    public String getDescription() {
        return "向指定内外部系统 URL 发送 GET/POST 请求，支持自动映射表单字段与流程实例信息";
    }

    @Override
    public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
    }

    @Override
    public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        Map<String, String> audit = new HashMap<>(4);
        if (triggerConfig == null) {
            return audit;
        }
        String url = triggerConfig.get("url") != null ? String.valueOf(triggerConfig.get("url")) : null;
        if (CharSequenceUtil.isBlank(url)) {
            log.warn("[HttpWebhookTriggerAction] URL 为空，跳过执行, node={}", nodeModel != null ? nodeModel.getNodeName() : "");
            audit.put("status", "SKIPPED");
            return audit;
        }
        BpmHttpSecurityGuard.checkUrl(url, httpAllowedDomains);
        String method = triggerConfig.get("method") != null ? String.valueOf(triggerConfig.get("method")).toUpperCase() : "POST";

        Map<String, Object> payload = new HashMap<>();
        payload.put("instanceId", execution != null && execution.getBpmInstance() != null ? execution.getBpmInstance().getId() : null);
        payload.put("taskId", execution != null && execution.getBpmTask() != null ? execution.getBpmTask().getId() : null);
        payload.put("nodeKey", nodeModel != null ? nodeModel.getNodeKey() : null);
        payload.put("nodeName", nodeModel != null ? nodeModel.getNodeName() : null);
        payload.put("params", resolvedParams);

        HttpRequest request = "GET".equals(method)
                ? HttpUtil.createGet(url).form(resolvedParams)
                : HttpUtil.createPost(url).body(JsonUtils.toJsonString(payload));
        try (HttpResponse resp = request.timeout(DEFAULT_TIMEOUT_MS).execute()) {
            int status = resp.getStatus();
            String body = resp.body();
            audit.put("status", String.valueOf(status));
            audit.put("body", body != null && body.length() > 4000 ? body.substring(0, 4000) : body);
            log.info("[HttpWebhookTriggerAction] 调用完成, method={}, url={}, status={}", method, url, status);
            if (status >= 400) {
                throw new IllegalStateException("HTTP 调用返回异常状态码: " + status + ", body=" + audit.get("body"));
            }
        }
        return audit;
    }
}
