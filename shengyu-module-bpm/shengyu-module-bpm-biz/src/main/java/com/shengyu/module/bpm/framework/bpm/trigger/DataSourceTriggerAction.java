package com.shengyu.module.bpm.framework.bpm.trigger;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.util.HashMap;
import java.util.Map;

/**
 * 动态数据源调用动作处理器（复用 sy_bpm_datasource，支持在触发器/前后置/生命周期钩子中执行）
 */
@Slf4j
@Component
public class DataSourceTriggerAction implements BpmTriggerActionHandler {

    @Resource
    private BpmDataSourceService bpmDataSourceService;

    @Override
    public String getActionCode() {
        return "datasource";
    }

    @Override
    public String getActionName() {
        return "动态数据源执行";
    }

    @Override
    public String getDescription() {
        return "按 dsCode 调用数据源注册中心的 SQL / HTTP / Bean 服务并可映射出参回写流程变量";
    }

    @Override
    public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
    }

    @Override
    public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        String dsCode = triggerConfig != null && triggerConfig.get("dsCode") != null
                ? String.valueOf(triggerConfig.get("dsCode")).trim()
                : "";
        if (CharSequenceUtil.isBlank(dsCode)) {
            throw new IllegalArgumentException("datasource 动作必须配置 dsCode");
        }
        Object res = bpmDataSourceService.execute(dsCode, resolvedParams);
        Map<String, String> audit = new HashMap<>(4);
        audit.put("status", "OK");
        audit.put("body", res != null ? JsonUtils.toJsonString(res) : "");
        return audit;
    }
}
