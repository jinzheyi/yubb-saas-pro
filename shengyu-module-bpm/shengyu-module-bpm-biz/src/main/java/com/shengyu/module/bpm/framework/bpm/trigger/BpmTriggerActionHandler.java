package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;

import java.util.Collections;
import java.util.Map;

/**
 * BPM 触发器动作扩展接口（注册中心模式）
 */
public interface BpmTriggerActionHandler {

    /**
     * 动作唯一编码，如 http_webhook、system_log
     */
    String getActionCode();

    /**
     * 动作中文名称
     */
    String getActionName();

    /**
     * 动作说明
     */
    String getDescription();

    /**
     * 执行具体动作
     */
    void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams);

    /**
     * 执行并返回审计信息（status / body），默认委托给 execute
     */
    default Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                 Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        execute(nodeModel, execution, triggerConfig, resolvedParams);
        return Collections.singletonMap("status", "OK");
    }

}
