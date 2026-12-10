package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.handler.impl.SimpleConditionNodeHandler;
import com.shengyu.framework.bpm.core.model.NodeModel;
import java.util.Map;
import java.util.Objects;
import javax.annotation.Resource;
import cn.hutool.core.map.MapUtil;
import org.springframework.stereotype.Component;

@Component
public class FlowConditionNodeHandler extends SimpleConditionNodeHandler {

    @Resource
    private IBpmProcessFormService flwProcessFormService;

    @Override
    public Map<String, Object> getArgs(BpmContext flowLongContext, Execution execution, NodeModel nodeModel) {
        BpmInstance flwInstance = execution.getBpmInstance();
        if (null != flwInstance) {
            NodeModel parentNode = nodeModel.getParentNode();
            if (null != parentNode && parentNode.triggerNode() && Objects.equals(2, parentNode.getTriggerType())) {
                Map<String, Object> formArgs = flwProcessFormService.getArgsByInstanceId(flwInstance.getId());
                if (MapUtil.isNotEmpty(execution.getArgs())) {
                    formArgs.putAll(execution.getArgs());
                }
                return formArgs;
            }
        }
        return FlowForm.flowArgs(execution.getArgs());
    }
}

