package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.common.enums.InstanceEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.bpm.core.spi.BpmLifecycleHookSpi;
import com.shengyu.framework.bpm.core.spring.event.InstanceEvent;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 流程全局生命周期业务钩子调度器：
 * - beforeSubmit: 发起前同步校验（失败抛 ServiceException 阻断发起）
 * - onStart / onApproveEnd / onTerminate: 监听 InstanceEvent 异步执行并记录至 sy_bpm_trigger_log
 */
@Slf4j
@Component
public class BpmLifecycleHookDispatcher implements BpmLifecycleHookSpi {

    @Resource
    private FlowTaskTrigger flowTaskTrigger;

    @Lazy
    @Autowired(required = false)
    private IBpmProcessConfigureService bpmProcessConfigureService;

    @Lazy
    @Autowired(required = false)
    private BpmEngine bpmEngine;

    @Lazy
    @Autowired(required = false)
    private BpmProcessFormExtMapper bpmProcessFormExtMapper;

    @SuppressWarnings("unchecked")
    public void executeBeforeSubmit(Long processId, String formJson, Map<String, Object> extraVars) {
        if (processId == null || bpmProcessConfigureService == null) {
            return;
        }
        BpmProcessConfigure configure = bpmProcessConfigureService.getByProcessId(processId);
        if (configure == null || configure.getProcessSetting() == null) {
            return;
        }
        Map<String, Object> hooks = configure.getProcessSetting().getLifecycleHooks();
        if (hooks == null) {
            return;
        }
        Object rawList = hooks.get("beforeSubmit");
        if (!(rawList instanceof List) || ((List<?>) rawList).isEmpty()) {
            return;
        }
        Map<String, Object> vars = new HashMap<>();
        if (CharSequenceUtil.isNotBlank(formJson)) {
            Map<String, Object> formMap = FlowForm.convertArgs(formJson);
            if (formMap != null) {
                vars.putAll(formMap);
            }
        }
        com.shengyu.framework.security.core.LoginUser loginUser = com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUser();
        if (loginUser != null) {
            vars.putIfAbsent("startUserId", String.valueOf(loginUser.getId()));
            if (loginUser.getNickname() != null) {
                vars.putIfAbsent("startUserName", loginUser.getNickname());
            }
        }
        if (extraVars != null) {
            vars.putAll(extraVars);
        }
        for (Map<String, Object> hook : sortHooks((List<?>) rawList)) {
            try {
                Map<String, Object> res = flowTaskTrigger.executeHookItem(
                        null, null, "lifecycle_beforeSubmit", "提交前校验", hook, vars, true);
                if (res != null && Boolean.FALSE.equals(res.get("valid"))) {
                    String msg = res.get("message") != null ? String.valueOf(res.get("message")) : "提交前业务校验未通过";
                    throw new ServiceException(400, msg);
                }
                if (extraVars != null && res != null && res.get("updatedFields") instanceof Map) {
                    extraVars.putAll((Map<String, Object>) res.get("updatedFields"));
                }
            } catch (ServiceException se) {
                throw se;
            } catch (Exception e) {
                throw new ServiceException(400, "提交前业务校验失败: " + e.getMessage());
            }
        }
    }

    @EventListener
    public void onInstanceEvent(InstanceEvent event) {
        if (event == null || event.getEventType() == null || event.getBpmInstance() == null || bpmEngine == null) {
            return;
        }
        String phase = mapPhase(event.getEventType());
        if (phase == null) {
            return;
        }
        BpmInstance instance = event.getBpmInstance();
        Long tenantId = instance.getTenantId();
        Runnable run = () -> dispatchInstanceHooks(instance, phase);
        if (tenantId != null) {
            TenantUtils.execute(tenantId, run);
        } else {
            run.run();
        }
    }

    @SuppressWarnings("unchecked")
    private void dispatchInstanceHooks(BpmInstance instance, String phase) {
        try {
            BpmExtInstance ext = bpmEngine.queryService().getExtInstance(instance.getId());
            if (ext == null || CharSequenceUtil.isBlank(ext.getProcessSetting())) {
                return;
            }
            BpmProcessSetting setting = BpmContext.fromJson(ext.getProcessSetting(), BpmProcessSetting.class);
            if (setting == null || setting.getLifecycleHooks() == null) {
                return;
            }
            Object rawList = setting.getLifecycleHooks().get(phase);
            if (!(rawList instanceof List) || ((List<?>) rawList).isEmpty()) {
                return;
            }
            Map<String, Object> vars = new HashMap<>();
            // 1. 加载流程实例提交的表单字段（供条件评估与 formField 参数映射使用）
            if (bpmProcessFormExtMapper != null) {
                BpmProcessForm form = bpmProcessFormExtMapper.selectOne(
                        new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmProcessForm>()
                                .eq(BpmProcessForm::getInstanceId, instance.getId())
                                .last("LIMIT 1"));
                if (form != null && CharSequenceUtil.isNotBlank(form.getContent())) {
                    Map<String, Object> formVars = FlowForm.convertArgs(form.getContent());
                    if (formVars != null) {
                        vars.putAll(formVars);
                    }
                }
            }
            // 2. 合并运行时实例变量与历史实例变量
            BpmInstance activeInst = bpmEngine.queryService().getInstance(instance.getId());
            if (activeInst != null) {
                Map<String, Object> activeVars = activeInst.variableToMap();
                if (activeVars != null) {
                    vars.putAll(activeVars);
                }
            }
            Map<String, Object> hisVars = instance.variableToMap();
            if (hisVars != null) {
                vars.putAll(hisVars);
            }
            vars.putIfAbsent("instanceId", instance.getId());
            vars.putIfAbsent("processId", instance.getProcessId());
            vars.putIfAbsent("startUserId", instance.getCreateId());
            vars.putIfAbsent("startUserName", instance.getCreateBy());

            for (Map<String, Object> hook : sortHooks((List<?>) rawList)) {
                boolean throwOnErr = "block".equals(hook.get("onError"));
                flowTaskTrigger.executeHookItem(
                        instance.getId(), null, "lifecycle_" + phase, "生命周期钩子:" + phase, hook, vars, throwOnErr);
            }
        } catch (Exception e) {
            log.error("[BpmLifecycleHookDispatcher] 执行实例钩子异常, instanceId={}, phase={}", instance.getId(), phase, e);
        }
    }

    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> sortHooks(List<?> rawList) {
        List<Map<String, Object>> list = new java.util.ArrayList<>();
        for (Object obj : rawList) {
            if (obj instanceof Map) {
                list.add((Map<String, Object>) obj);
            }
        }
        list.sort(java.util.Comparator.comparingInt(m -> {
            Object o = m.get("order");
            return o instanceof Number ? ((Number) o).intValue() : 0;
        }));
        return list;
    }

    private String mapPhase(InstanceEventType eventType) {
        if (eventType == InstanceEventType.start) return "onStart";
        if (eventType == InstanceEventType.end || eventType == InstanceEventType.autoComplete) return "onApproveEnd";
        if (eventType == InstanceEventType.rejectComplete
                || eventType == InstanceEventType.revokeComplete
                || eventType == InstanceEventType.timeoutComplete
                || eventType == InstanceEventType.autoReject) {
            return "onTerminate";
        }
        return null;
    }
}
