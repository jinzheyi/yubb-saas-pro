package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.handler.impl.SimpleConditionNodeHandler;
import com.shengyu.framework.bpm.core.model.NodeModel;
import java.util.Map;
import java.util.Objects;
import jakarta.annotation.Resource;
import cn.hutool.core.map.MapUtil;
import org.springframework.stereotype.Component;

@Component
public class BpmConditionNodeHandler extends SimpleConditionNodeHandler {

    @Resource
    private IBpmProcessFormService bpmProcessFormService;

    @Override
    public Map<String, Object> getArgs(BpmContext bpmContext, Execution execution, NodeModel nodeModel) {
        BpmInstance bpmInstance = execution.getBpmInstance();
        if (null != bpmInstance) {
            NodeModel parentNode = nodeModel.getParentNode();
            if (null != parentNode && parentNode.triggerNode() && Objects.equals(2, parentNode.getTriggerType())) {
                Map<String, Object> formArgs = bpmProcessFormService.getArgsByInstanceId(bpmInstance.getId());
                if (MapUtil.isNotEmpty(execution.getArgs())) {
                    formArgs.putAll(execution.getArgs());
                }
                return formArgs;
            }
        }
        return BpmFormHelper.flowArgs(execution.getArgs());
    }
}

