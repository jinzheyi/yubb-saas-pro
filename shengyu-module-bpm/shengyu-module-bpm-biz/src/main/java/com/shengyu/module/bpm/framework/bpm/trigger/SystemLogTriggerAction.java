package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;

import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.Map;

/**
 * 内置系统日志触发器动作
 */
@Slf4j
@Component
public class SystemLogTriggerAction implements BpmTriggerActionHandler {

    @Override
    public String getActionCode() {
        return "system_log";
    }

    @Override
    public String getActionName() {
        return "流程节点审计日志记录";
    }

    @Override
    public String getDescription() {
        return "记录当前流程节点上下文与映射参数至系统审计日志（可用于调试与事件观测）";
    }

    @Override
    public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        Long instanceId = execution.getBpmInstance() != null ? execution.getBpmInstance().getId() : null;
        log.info("[SystemLogTriggerAction] instanceId={}, nodeKey={}, nodeName={}, params={}",
                instanceId, nodeModel.getNodeKey(), nodeModel.getNodeName(), resolvedParams);
    }
}
