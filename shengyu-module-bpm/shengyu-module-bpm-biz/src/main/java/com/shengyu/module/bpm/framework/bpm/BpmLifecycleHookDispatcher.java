package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.common.enums.InstanceEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.bpm.core.spi.BpmLifecycleHookSpi;
import com.shengyu.framework.bpm.core.spring.event.BpmEvent;
import com.shengyu.framework.bpm.core.spring.event.InstanceEvent;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 流程全局生命周期业务钩子调度器：
 * - beforeSubmit: 发起前同步校验（失败抛 ServiceException 阻断发起）
 * - onStart / onApproveEnd / onTerminate: 监听 InstanceEvent 异步执行并记录至 sy_bpm_trigger_log
 */
@Slf4j
@Component
public class BpmLifecycleHookDispatcher implements BpmLifecycleHookSpi {

    @Resource
    private BpmTaskTrigger bpmTaskTrigger;

    /**
     * 已由发起主链路在表单落库后同步触发 onStart 的实例（带时间戳防内存泄漏），避免异步事件重复执行
     */
    private static final long START_DISPATCHED_TTL_MS = 5 * 60_000L;
    private static final int START_DISPATCHED_MAX_SIZE = 4096;
    private final Map<Long, Long> startDispatched = new ConcurrentHashMap<>();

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
            Map<String, Object> formMap = BpmFormHelper.convertArgs(formJson);
            if (formMap != null) {
                vars.putAll(formMap);
            }
        }
        com.shengyu.framework.security.core.LoginUser loginUser = com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUser();
        if (loginUser != null) {
            vars.putIfAbsent("startUserId", String.valueOf(loginUser.getId()));
            if (loginUser.getNickname() != null) {
                // 双命名兼容：startUserName 历史裸变量，startUserNickname 与 ${sys.startUserNickname} 统一
                vars.putIfAbsent("startUserName", loginUser.getNickname());
                vars.putIfAbsent("startUserNickname", loginUser.getNickname());
            }
        }
        if (extraVars != null) {
            vars.putAll(extraVars);
        }
        for (Map<String, Object> hook : sortHooks((List<?>) rawList)) {
            try {
                Map<String, Object> res = bpmTaskTrigger.executeHookItem(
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

    /**
     * 发起主链路在表单落库后同步触发 onStart（保证钩子内可读到表单字段；block 模式失败可阻断发起）
     */
    public void executeOnStart(Long instanceId) {
        if (instanceId == null || bpmEngine == null) {
            return;
        }
        BpmHisInstance his = bpmEngine.queryService().getHistInstance(instanceId);
        if (his == null) {
            his = new BpmHisInstance();
            his.setId(instanceId);
        }
        final BpmHisInstance target = his;
        Long tenantId = target.getTenantId() != null ? target.getTenantId() : TenantContextHolder.getTenantId();
        Runnable run = () -> dispatchInstanceHooks(target, "onStart");
        long now = System.currentTimeMillis();
        if (startDispatched.size() >= START_DISPATCHED_MAX_SIZE) {
            startDispatched.entrySet().removeIf(entry -> now - entry.getValue() > START_DISPATCHED_TTL_MS);
        }
        startDispatched.put(instanceId, now);
        if (tenantId != null) {
            TenantUtils.execute(tenantId, run);
        } else {
            run.run();
        }
    }

    /**
     * 兼容通过 BpmEvent 内嵌 InstanceEvent 发布的场景（如删除实例、强制完成）
     */
    @EventListener
    public void onFlowEvent(BpmEvent event) {
        if (event == null || event.getInstanceEvent() == null) {
            return;
        }
        onInstanceEvent(event.getInstanceEvent());
    }

    @EventListener
    public void onInstanceEvent(InstanceEvent event) {
        if (event == null || event.getEventType() == null || event.getBpmInstance() == null || bpmEngine == null) {
            return;
        }
        // 发起事件若已在表单落库后同步执行过，则跳过异步重复执行
        if (event.getEventType() == InstanceEventType.start && startDispatched.remove(event.getBpmInstance().getId()) != null) {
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
                    Map<String, Object> formVars = BpmFormHelper.convertArgs(form.getContent());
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
            // 双命名兼容：startUserName 历史裸变量，startUserNickname 与 ${sys.startUserNickname} 统一
            vars.putIfAbsent("startUserName", instance.getCreateBy());
            vars.putIfAbsent("startUserNickname", instance.getCreateBy());

            for (Map<String, Object> hook : sortHooks((List<?>) rawList)) {
                // syncMode：block=失败即中断后续钩子并向上抛出（onStart 可阻断发起）；async=失败记录重试台账继续；ignore=失败仅记录
                String syncMode = hook.get("syncMode") != null ? String.valueOf(hook.get("syncMode")) : "async";
                boolean throwOnErr = "block".equals(syncMode) || "block".equals(hook.get("onError"));
                try {
                    bpmTaskTrigger.executeHookItem(
                            instance.getId(), null, "lifecycle_" + phase, "生命周期钩子:" + phase, hook, vars, throwOnErr);
                } catch (RuntimeException e) {
                    log.error("[BpmLifecycleHookDispatcher] 生命周期钩子执行失败, instanceId={}, phase={}, syncMode={}",
                            instance.getId(), phase, syncMode, e);
                    if (throwOnErr) {
                        throw e;
                    }
                }
            }
        } catch (RuntimeException e) {
            // block 模式需要让调用方感知失败（同步 onStart 时回滚发起；异步事件时由 Spring 记录）
            throw e;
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
                || eventType == InstanceEventType.autoReject
                || eventType == InstanceEventType.forceComplete
                || eventType == InstanceEventType.remove) {
            return "onTerminate";
        }
        return null;
    }
}
