package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.spi.BpmNodeHandlerSpi;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.*;

/**
 * 节点前置处理器（preHandlers）与后置处理器（postHandlers）统一执行器
 */
@Slf4j
@Component
public class BpmNodeHandlerExecutor implements BpmNodeHandlerSpi {

    @Resource
    private BpmTaskTrigger bpmTaskTrigger;

    @Lazy
    @Autowired(required = false)
    private BpmEngine bpmEngine;

    @Lazy
    @Autowired(required = false)
    private BpmProcessFormExtMapper bpmProcessFormExtMapper;

    @SuppressWarnings("unchecked")
    public void executePreHandlers(NodeModel nodeModel, BpmTask task) {
        if (nodeModel == null || nodeModel.getExtendConfig() == null || task == null) {
            return;
        }
        Object rawList = nodeModel.getExtendConfig().get("preHandlers");
        if (!(rawList instanceof List) || ((List<?>) rawList).isEmpty()) {
            return;
        }
        List<Map<String, Object>> handlers = sortHandlers((List<?>) rawList);
        Map<String, Object> vars = loadInstanceVars(task.getInstanceId());
        vars.put("taskId", task.getId());
        vars.put("taskKey", task.getTaskKey());
        vars.put("nodeName", nodeModel.getNodeName());
        for (Map<String, Object> h : handlers) {
            boolean blockOnErr = "block".equals(h.get("onError"))
                    || ("validate_rule".equals(h.get("actionCode")) && !"ignore".equals(h.get("onError")));
            try {
                bpmTaskTrigger.executeHookItem(
                        task.getInstanceId(), task.getId(),
                        nodeModel.getNodeKey(), "前置处理器:" + nodeModel.getNodeName(),
                        h, vars, blockOnErr);
            } catch (ServiceException se) {
                if (blockOnErr) {
                    throw se;
                }
            } catch (Exception e) {
                if (blockOnErr) {
                    throw new ServiceException(400, "节点前置处理器执行失败: " + e.getMessage());
                }
            }
        }
    }

    public void executePostHandlers(BpmTask task, String actionType) {
        if (task == null) {
            return;
        }
        executePostHandlers(task.getInstanceId(), task.getTaskKey(), task.getId(), actionType);
    }

    /**
     * 后置处理器统一入口：支持撤回/转交/加签/跳转等没有当前 BpmTask 实体的场景（按实例+节点Key定位）
     */
    @SuppressWarnings("unchecked")
    public void executePostHandlers(Long instanceId, String taskKey, Long taskId, String actionType) {
        if (bpmEngine == null || instanceId == null || CharSequenceUtil.isBlank(taskKey)) {
            return;
        }
        NodeModel nodeModel = resolveNodeModel(instanceId, taskKey);
        if (nodeModel == null || nodeModel.getExtendConfig() == null) {
            return;
        }
        Object rawList = nodeModel.getExtendConfig().get("postHandlers");
        if (!(rawList instanceof List) || ((List<?>) rawList).isEmpty()) {
            return;
        }
        List<Map<String, Object>> handlers = sortHandlers((List<?>) rawList);
        Map<String, Object> vars = loadInstanceVars(instanceId);
        vars.put("taskId", taskId);
        vars.put("taskKey", taskKey);
        vars.put("nodeName", nodeModel.getNodeName());
        vars.put("actionType", actionType);
        com.shengyu.framework.security.core.LoginUser loginUser = com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUser();
        if (loginUser != null) {
            vars.put("operatorId", String.valueOf(loginUser.getId()));
            if (loginUser.getNickname() != null) {
                vars.put("operatorName", loginUser.getNickname());
            }
        }
        for (Map<String, Object> h : handlers) {
            String onAction = h.get("onAction") != null ? String.valueOf(h.get("onAction")) : "approve";
            if (!"all".equals(onAction) && !onAction.equals(actionType)) {
                continue;
            }
            boolean isSync = "sync".equals(h.get("syncMode")) || "validate_rule".equals(h.get("actionCode"));
            boolean blockOnErr = isSync && !"ignore".equals(h.get("onError"));
            try {
                bpmTaskTrigger.executeHookItem(
                        instanceId, taskId,
                        nodeModel.getNodeKey(), "后置处理器:" + nodeModel.getNodeName(),
                        h, vars, blockOnErr);
            } catch (ServiceException se) {
                if (blockOnErr) {
                    throw se;
                }
            } catch (Exception e) {
                if (blockOnErr) {
                    throw new ServiceException(400, "节点后置处理器执行失败（事务已回滚）: " + e.getMessage());
                }
            }
        }
    }

    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> sortHandlers(List<?> rawList) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (Object obj : rawList) {
            if (obj instanceof Map) {
                list.add((Map<String, Object>) obj);
            }
        }
        list.sort(Comparator.comparingInt(m -> {
            Object o = m.get("order");
            return o instanceof Number ? ((Number) o).intValue() : 0;
        }));
        return list;
    }

    private Map<String, Object> loadInstanceVars(Long instanceId) {
        if (instanceId == null || bpmEngine == null) return new HashMap<>();
        Map<String, Object> result = new HashMap<>();
        // 1. 兜底加载流程表单字段（终审结束/拒绝终止后运行态实例已被移除时仍可读到表单数据）
        if (bpmProcessFormExtMapper != null) {
            try {
                BpmProcessForm form = bpmProcessFormExtMapper.selectOne(
                        new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmProcessForm>()
                                .eq(BpmProcessForm::getInstanceId, instanceId)
                                .last("LIMIT 1"));
                if (form != null && CharSequenceUtil.isNotBlank(form.getContent())) {
                    Map<String, Object> formVars = BpmFormHelper.convertArgs(form.getContent());
                    if (formVars != null) {
                        result.putAll(formVars);
                    }
                }
            } catch (Exception ignored) {
                // ignore
            }
        }
        // 2. 加载运行态实例变量；若实例已结束则回退历史实例
        BpmInstance inst = bpmEngine.queryService().getInstance(instanceId);
        if (inst == null) {
            inst = bpmEngine.queryService().getHistInstance(instanceId);
        }
        if (inst != null) {
            Map<String, Object> vars = inst.variableToMap();
            if (vars != null) {
                result.putAll(vars);
            }
            result.putIfAbsent("instanceId", inst.getId());
            result.putIfAbsent("processId", inst.getProcessId());
            result.putIfAbsent("startUserId", inst.getCreateId());
            // 发起人姓名双命名：startUserName 为历史裸变量（存量流程定义兼容），startUserNickname 与 ${sys.startUserNickname} 规范统一
            result.putIfAbsent("startUserName", inst.getCreateBy());
            result.putIfAbsent("startUserNickname", inst.getCreateBy());
        }
        return result;
    }

    private NodeModel resolveNodeModel(Long instanceId, String taskKey) {
        if (instanceId == null || CharSequenceUtil.isBlank(taskKey) || bpmEngine == null) return null;
        BpmExtInstance ext = bpmEngine.queryService().getExtInstance(instanceId);
        if (ext == null || CharSequenceUtil.isBlank(ext.getModelContent())) return null;
        ProcessModel model = BpmContext.fromJson(ext.getModelContent(), ProcessModel.class);
        if (model == null || model.getNodeConfig() == null) return null;
        return model.getNode(taskKey);
    }
}
