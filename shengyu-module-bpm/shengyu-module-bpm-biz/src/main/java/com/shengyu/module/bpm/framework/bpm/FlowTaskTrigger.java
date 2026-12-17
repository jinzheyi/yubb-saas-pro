package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.http.HttpResponse;
import cn.hutool.http.HttpUtil;
import com.shengyu.framework.bpm.common.core.FlowTriggerArgs;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.TaskTrigger;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.FlowBusinessTriggerArgs;
import com.shengyu.framework.bpm.core.dao.BpmInstanceDao;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.rule.BpmBuiltinActionExecutor;
import com.shengyu.framework.bpm.core.rule.BpmRuleConditionEvaluator;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmAction;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmTriggerActionHandler;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Component;
import org.springframework.util.ReflectionUtils;

import javax.annotation.PostConstruct;
import java.lang.reflect.Method;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.locks.ReentrantLock;
import java.util.function.Function;

/**
 * 流程触发器统一调度器：
 * - 支持通过 extendConfig.triggerConfig.actionCode 路由至 BpmTriggerActionHandler 注册中心
 * - 兼容旧版 extendConfig.args JSON
 * - 使用 Redisson 分布式锁 + 多租户/安全上下文透传
 */
@Slf4j
@Component
public class FlowTaskTrigger implements TaskTrigger {

    private static final int DEFAULT_HTTP_TIMEOUT_MS = 5000;
    private final Map<Long, ReentrantLock> fallbackLocks = new ConcurrentHashMap<>();

    @Autowired(required = false)
    private RedissonClient redissonClient;

    @Autowired(required = false)
    private List<BpmTriggerActionHandler> actionHandlers;

    @Autowired(required = false)
    private BpmTriggerLogMapper bpmTriggerLogMapper;

    @Autowired(required = false)
    private BpmTaskExtMapper bpmTaskExtMapper;

    @Lazy
    @Autowired(required = false)
    private BpmEngine flowLongEngine;

    @Autowired(required = false)
    private ApplicationContext applicationContext;

    @Autowired(required = false)
    private BpmBuiltinActionExecutor bpmBuiltinActionExecutor;

    @Autowired(required = false)
    private BpmInstanceDao bpmInstanceDao;

    @Autowired(required = false)
    private BpmProcessFormExtMapper bpmProcessFormExtMapper;

    private final Map<String, BpmActionTarget> dynamicActions = new ConcurrentHashMap<>();

    private static class BpmActionTarget {
        final Object bean;
        final Method method;
        final BpmAction meta;
        BpmActionTarget(Object bean, Method method, BpmAction meta) {
            this.bean = bean;
            this.method = method;
            this.meta = meta;
        }
    }

    @PostConstruct
    public void scanBpmActions() {
        if (applicationContext == null) return;
        for (String beanName : applicationContext.getBeanDefinitionNames()) {
            try {
                Object bean = applicationContext.getBean(beanName);
                Class<?> targetClass = org.springframework.aop.support.AopUtils.getTargetClass(bean);
                ReflectionUtils.doWithMethods(targetClass, m -> {
                    BpmAction ann = m.getAnnotation(BpmAction.class);
                    if (ann != null && CharSequenceUtil.isNotBlank(ann.code())) {
                        dynamicActions.put(ann.code(), new BpmActionTarget(bean, m, ann));
                    }
                });
            } catch (Exception ignored) {
                // 忽略延迟或非单例 Bean
            }
        }
    }

    public List<Map<String, Object>> listDynamicActionMetas() {
        List<Map<String, Object>> list = new ArrayList<>();
        dynamicActions.forEach((code, target) -> {
            Map<String, Object> item = new HashMap<>(8);
            item.put("actionCode", code);
            item.put("actionName", target.meta.name());
            item.put("description", target.meta.description());
            item.put("category", "backend_action");
            item.put("sourceType", "@BpmAction");
            item.put("sourceLocation", "Java服务: " + target.bean.getClass().getSimpleName() + "#" + target.method.getName());
            item.put("inputParams", parseParamSpecs(target.meta.inputParams(), true));
            item.put("outputParams", parseParamSpecs(target.meta.outputParams(), false));
            list.add(item);
        });
        return list;
    }

    private List<Map<String, String>> parseParamSpecs(String[] specs, boolean isInput) {
        if (specs == null || specs.length == 0) {
            return Collections.emptyList();
        }
        List<Map<String, String>> list = new ArrayList<>(specs.length);
        for (String spec : specs) {
            if (CharSequenceUtil.isBlank(spec)) continue;
            String[] parts = spec.split(":", -1);
            Map<String, String> m = new HashMap<>(4);
            m.put("key", parts[0].trim());
            m.put("label", parts.length > 1 ? parts[1].trim() : parts[0].trim());
            if (isInput) {
                m.put("defaultSourceType", parts.length > 2 && CharSequenceUtil.isNotBlank(parts[2]) ? parts[2].trim() : "formField");
                m.put("defaultSourceValue", parts.length > 3 ? parts[3].trim() : parts[0].trim());
            }
            list.add(m);
        }
        return list;
    }

    @Override
    @SuppressWarnings("unchecked")
    public boolean execute(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish) {
        Long tenantId = TenantContextHolder.getTenantId();
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Map<String, Object> extendConfig = nodeModel.getExtendConfig();
        Object rawTriggerConfig = extendConfig != null ? extendConfig.get("triggerConfig") : null;
        String execMode = rawTriggerConfig instanceof Map && ((Map<String, Object>) rawTriggerConfig).get("execMode") != null
                ? String.valueOf(((Map<String, Object>) rawTriggerConfig).get("execMode"))
                : "async";
        log.info("[FlowTaskTrigger] 触发节点={}, execMode={}, tenantId={}", nodeModel.getNodeName(), execMode, tenantId);
        if ("sync".equalsIgnoreCase(execMode)) {
            doInvokeAndFinish(nodeModel, execution, finish);
            return true;
        }
        CompletableFuture.runAsync(() -> runWithContext(nodeModel, execution, finish, tenantId, loginUser));
        return true;
    }

    private void runWithContext(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish,
                                Long tenantId, LoginUser loginUser) {
        Runnable task = () -> {
            LoginUser previousUser = SecurityFrameworkUtils.getLoginUser();
            try {
                if (loginUser != null) {
                    SecurityFrameworkUtils.setLoginUser(loginUser, null);
                }
                asyncExec(nodeModel, execution, finish);
            } finally {
                if (previousUser != null) {
                    SecurityFrameworkUtils.setLoginUser(previousUser, null);
                }
            }
        };

        if (tenantId != null) {
            TenantUtils.execute(tenantId, task);
        } else {
            task.run();
        }
    }

    public void asyncExec(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish) {
        BpmTask flwTask = execution.getBpmTask();
        if (flwTask == null || flwTask.getId() == null) {
            return;
        }
        Long taskId = flwTask.getId();
        if (redissonClient != null) {
            RLock rLock = redissonClient.getLock("bpm:trigger:task:" + taskId);
            boolean locked = false;
            try {
                locked = rLock.tryLock(0, 60, TimeUnit.SECONDS);
                if (!locked) {
                    return;
                }
                doInvokeAndFinish(nodeModel, execution, finish);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                log.error("[FlowTaskTrigger] 获取分布式锁被中断, taskId={}", taskId, e);
            } finally {
                if (locked && rLock.isHeldByCurrentThread()) {
                    rLock.unlock();
                }
            }
            return;
        }

        ReentrantLock localLock = fallbackLocks.computeIfAbsent(taskId, k -> new ReentrantLock());
        if (localLock.tryLock()) {
            try {
                doInvokeAndFinish(nodeModel, execution, finish);
            } finally {
                localLock.unlock();
                fallbackLocks.remove(taskId, localLock);
            }
        }
    }

    @SuppressWarnings("unchecked")
    private void doInvokeAndFinish(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish) {
        long startMs = System.currentTimeMillis();
        Map<String, Object> extendConfig = nodeModel.getExtendConfig();
        Object rawTriggerConfig = extendConfig != null ? extendConfig.get("triggerConfig") : null;
        Map<String, Object> triggerConfig = rawTriggerConfig instanceof Map
                ? (Map<String, Object>) rawTriggerConfig
                : null;
        String actionCode = triggerConfig != null && triggerConfig.get("actionCode") != null
                ? String.valueOf(triggerConfig.get("actionCode"))
                : "http_webhook";
        String failStrategy = triggerConfig != null && triggerConfig.get("failStrategy") != null
                ? String.valueOf(triggerConfig.get("failStrategy"))
                : "ignore";
        Map<String, Object> resolvedParams = triggerConfig != null
                ? resolveParamMappings(triggerConfig, execution)
                : new HashMap<>();

        BpmTriggerLog logRecord = initTriggerLog(nodeModel, execution, triggerConfig, actionCode, resolvedParams, extendConfig);
        boolean shouldFinish = true;
        try {
            if (triggerConfig != null) {
                BpmTriggerActionHandler matched = findHandler(actionCode);
                if (matched == null) {
                    throw new IllegalStateException("未找到触发器动作处理器 actionCode=" + actionCode);
                }
                Map<String, String> audit = matched.executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
                applyOutputMapping(triggerConfig, audit, execution);
                markLogSuccess(logRecord, audit, startMs);
            } else {
                // 兼容旧版 args JSON
                String args = extendConfig != null ? (String) extendConfig.get("args") : null;
                if (CharSequenceUtil.isNotBlank(args)) {
                    FlowTriggerArgs flowTriggerArgs = JsonUtils.parseObject(args, FlowTriggerArgs.class);
                    if (flowTriggerArgs != null && CharSequenceUtil.isNotBlank(flowTriggerArgs.getUrl())) {
                        FlowBusinessTriggerArgs payload = new FlowBusinessTriggerArgs();
                        payload.setFlowTriggerArgs(flowTriggerArgs);
                        payload.setFlwInstance(execution.getBpmInstance());
                        payload.setFlwTask(execution.getBpmTask());
                        try (HttpResponse resp = HttpUtil.createPost(flowTriggerArgs.getUrl())
                                .body(JsonUtils.toJsonString(payload))
                                .timeout(DEFAULT_HTTP_TIMEOUT_MS)
                                .execute()) {
                            Map<String, String> audit = new HashMap<>(4);
                            audit.put("status", String.valueOf(resp.getStatus()));
                            audit.put("body", resp.body());
                            if (resp.getStatus() >= 400) {
                                throw new IllegalStateException("HTTP 状态码异常: " + resp.getStatus());
                            }
                            markLogSuccess(logRecord, audit, startMs);
                        }
                    } else {
                        markLogSuccess(logRecord, null, startMs);
                    }
                } else {
                    markLogSuccess(logRecord, null, startMs);
                }
            }
        } catch (Exception e) {
            log.error("[FlowTaskTrigger] 执行异常, taskId={}", execution.getBpmTask().getId(), e);
            boolean blockAndRetry = "block_and_retry".equals(failStrategy);
            if (blockAndRetry) {
                shouldFinish = false;
            }
            markLogFailure(logRecord, e, startMs, blockAndRetry);
        } finally {
            if (shouldFinish) {
                finish.apply(execution);
            }
        }
    }

    /**
     * 对失败的触发器审计记录进行补偿重试（供定时退避任务与人工一键重试共用）
     */
    @SuppressWarnings("unchecked")
    public boolean retryTriggerLog(BpmTriggerLog logRecord) {
        if (logRecord == null || bpmTriggerLogMapper == null) {
            return false;
        }
        long startMs = System.currentTimeMillis();
        int currentRetry = logRecord.getRetryCount() != null ? logRecord.getRetryCount() : 0;
        String actionCode = CharSequenceUtil.isNotBlank(logRecord.getActionCode()) ? logRecord.getActionCode() : "http_webhook";
        try {
            Map<String, Object> triggerConfig = CharSequenceUtil.isNotBlank(logRecord.getTriggerConfigJson())
                    ? JsonUtils.parseObject(logRecord.getTriggerConfigJson(), Map.class)
                    : new HashMap<>();
            Map<String, Object> resolvedParams = CharSequenceUtil.isNotBlank(logRecord.getResolvedParamsJson())
                    ? JsonUtils.parseObject(logRecord.getResolvedParamsJson(), Map.class)
                    : new HashMap<>();

            BpmTriggerActionHandler matched = findHandler(actionCode);
            if (matched == null) {
                throw new IllegalStateException("未找到触发器动作处理器 actionCode=" + actionCode);
            }
            NodeModel mockNode = new NodeModel();
            mockNode.setNodeKey(logRecord.getNodeKey());
            mockNode.setNodeName(logRecord.getNodeName());
            Map<String, String> audit = matched.executeWithAudit(mockNode, null, triggerConfig, resolvedParams);
            logRecord.setRetryCount(currentRetry + 1);
            markLogSuccess(logRecord, audit, startMs);

            // 若关联的触发器任务仍处于挂起待办态，自动推进流程
            if (logRecord.getTaskId() != null && bpmTaskExtMapper != null && flowLongEngine != null) {
                BpmTask pendingTask = bpmTaskExtMapper.selectById(logRecord.getTaskId());
                if (pendingTask != null) {
                    String tenantStr = logRecord.getTenantId() != null ? String.valueOf(logRecord.getTenantId()) : "1";
                    flowLongEngine.executeTask(pendingTask.getId(), BpmCreator.of(tenantStr, "0", "触发器补偿重试"), null, false);
                }
            }
            return true;
        } catch (Exception e) {
            int nextRetry = currentRetry + 1;
            logRecord.setRetryCount(nextRetry);
            logRecord.setDurationMs((int) (System.currentTimeMillis() - startMs));
            logRecord.setErrorMsg(truncateError(e));
            if (nextRetry >= 3) {
                logRecord.setExecStatus(3);
                logRecord.setNextRetryTime(null);
            } else {
                logRecord.setExecStatus(2);
                long delayMs = nextRetry == 1 ? 60_000L : 300_000L;
                logRecord.setNextRetryTime(new Date(System.currentTimeMillis() + delayMs));
            }
            bpmTriggerLogMapper.updateById(logRecord);
            log.warn("[FlowTaskTrigger] 触发器重试失败, logId={}, retryCount={}, err={}",
                    logRecord.getId(), nextRetry, e.getMessage());
            return false;
        }
    }

    private BpmTriggerLog initTriggerLog(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig,
                                         String actionCode, Map<String, Object> resolvedParams, Map<String, Object> extendConfig) {
        if (bpmTriggerLogMapper == null) {
            return null;
        }
        BpmTriggerLog record = new BpmTriggerLog();
        if (execution.getBpmInstance() != null) {
            record.setInstanceId(execution.getBpmInstance().getId());
        }
        if (execution.getBpmTask() != null) {
            record.setTaskId(execution.getBpmTask().getId());
        }
        record.setNodeKey(nodeModel.getNodeKey());
        record.setNodeName(nodeModel.getNodeName());
        record.setActionCode(actionCode);
        if (triggerConfig != null) {
            record.setRequestUrl(triggerConfig.get("url") != null ? String.valueOf(triggerConfig.get("url")) : null);
            record.setTriggerConfigJson(JsonUtils.toJsonString(triggerConfig));
        } else if (extendConfig != null && extendConfig.get("args") != null) {
            record.setRequestUrl(String.valueOf(extendConfig.get("args")));
        }
        record.setResolvedParamsJson(JsonUtils.toJsonString(resolvedParams));
        record.setRequestBody(JsonUtils.toJsonString(resolvedParams));
        record.setExecStatus(0);
        record.setRetryCount(0);
        bpmTriggerLogMapper.insert(record);
        return record;
    }

    private void markLogSuccess(BpmTriggerLog record, Map<String, String> audit, long startMs) {
        if (record == null || bpmTriggerLogMapper == null) {
            return;
        }
        record.setExecStatus(1);
        record.setNextRetryTime(null);
        record.setErrorMsg(null);
        record.setDurationMs((int) (System.currentTimeMillis() - startMs));
        if (audit != null) {
            record.setResponseStatus(audit.get("status"));
            record.setResponseBody(audit.get("body"));
        }
        bpmTriggerLogMapper.updateById(record);
    }

    private void markLogFailure(BpmTriggerLog record, Exception e, long startMs, boolean blockAndRetry) {
        if (record == null || bpmTriggerLogMapper == null) {
            return;
        }
        record.setExecStatus(blockAndRetry ? 2 : 3);
        record.setNextRetryTime(blockAndRetry ? new Date(System.currentTimeMillis() + 30_000L) : null);
        record.setDurationMs((int) (System.currentTimeMillis() - startMs));
        record.setErrorMsg(truncateError(e));
        bpmTriggerLogMapper.updateById(record);
    }

    private String truncateError(Exception e) {
        String msg = e.getMessage() != null ? e.getMessage() : e.getClass().getSimpleName();
        return msg.length() > 2000 ? msg.substring(0, 2000) : msg;
    }

    /**
     * 供流程生命周期钩子与节点前后置处理器统一调用，并记录到 sy_bpm_trigger_log
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> executeHookItem(Long instanceId, Long taskId, String nodeKey, String nodeName,
                                             Map<String, Object> hookConfig, Map<String, Object> vars, boolean throwOnFailure) {
        if (hookConfig == null) {
            return Collections.emptyMap();
        }
        // 多情况条件分流评估
        Object rawConds = hookConfig.get("conditions");
        if (rawConds instanceof List && !((List<?>) rawConds).isEmpty()) {
            String logic = hookConfig.get("conditionLogic") != null ? String.valueOf(hookConfig.get("conditionLogic")) : "AND";
            if (!BpmRuleConditionEvaluator.evaluate((List<?>) rawConds, logic, vars)) {
                Map<String, Object> skipped = new HashMap<>(4);
                skipped.put("skipped", true);
                skipped.put("valid", true);
                return skipped;
            }
        }

        long startMs = System.currentTimeMillis();
        String actionCode = hookConfig.get("actionCode") != null
                ? String.valueOf(hookConfig.get("actionCode"))
                : "datasource";
        Map<String, Object> resolvedParams = resolveHookParams(hookConfig, vars, instanceId);
        NodeModel mockNode = new NodeModel();
        mockNode.setNodeKey(nodeKey);
        mockNode.setNodeName(nodeName);
        BpmTriggerLog logRecord = null;
        if (bpmTriggerLogMapper != null) {
            logRecord = new BpmTriggerLog();
            logRecord.setInstanceId(instanceId);
            logRecord.setTaskId(taskId);
            logRecord.setNodeKey(nodeKey);
            logRecord.setNodeName(nodeName);
            logRecord.setActionCode(actionCode);
            logRecord.setTriggerConfigJson(JsonUtils.toJsonString(hookConfig));
            logRecord.setResolvedParamsJson(JsonUtils.toJsonString(resolvedParams));
            logRecord.setRequestBody(JsonUtils.toJsonString(resolvedParams));
            logRecord.setExecStatus(0);
            logRecord.setRetryCount(0);
            bpmTriggerLogMapper.insert(logRecord);
        }
        try {
            // 优先执行免代码内置动作（表单字段赋值 / 规则校验拦截）
            if (bpmBuiltinActionExecutor != null && bpmBuiltinActionExecutor.supports(actionCode)) {
                Map<String, Object> builtinRes = bpmBuiltinActionExecutor.execute(actionCode, hookConfig, vars, instanceId, false);
                Map<String, String> audit = new HashMap<>(4);
                audit.put("status", Boolean.FALSE.equals(builtinRes.get("valid")) ? "INVALID" : "OK");
                audit.put("body", JsonUtils.toJsonString(builtinRes));
                if (Boolean.FALSE.equals(builtinRes.get("valid"))) {
                    String errMsg = builtinRes.get("message") != null ? String.valueOf(builtinRes.get("message")) : "规则校验未通过";
                    if (throwOnFailure) {
                        throw new ServiceException(400, errMsg);
                    }
                }
                Object updatedObj = builtinRes.get("updatedFields");
                if (updatedObj instanceof Map && !((Map<?, ?>) updatedObj).isEmpty()) {
                    syncFormFields(instanceId, (Map<String, Object>) updatedObj);
                }
                markLogSuccess(logRecord, audit, startMs);
                return builtinRes;
            }

            BpmTriggerActionHandler matched = findHandler(actionCode);
            if (matched == null) {
                throw new IllegalStateException("未找到动作处理器 actionCode=" + actionCode);
            }
            Map<String, String> audit = matched.executeWithAudit(mockNode, null, hookConfig, resolvedParams);
            markLogSuccess(logRecord, audit, startMs);
            String body = audit != null ? audit.get("body") : null;
            Map<String, Object> respMap = Collections.emptyMap();
            if (CharSequenceUtil.isNotBlank(body) && body.trim().startsWith("{")) {
                Map<String, Object> parsed = JsonUtils.parseObject(body, Map.class);
                if (parsed != null) {
                    respMap = parsed;
                }
            }
            applyHookOutputMapping(hookConfig, respMap, vars, instanceId);
            return respMap;
        } catch (Exception e) {
            markLogFailure(logRecord, e, startMs, !throwOnFailure);
            if (throwOnFailure) {
                throw (e instanceof RuntimeException) ? (RuntimeException) e : new IllegalStateException(e.getMessage(), e);
            }
            log.warn("[FlowTaskTrigger] Hook 执行失败(已记入重试台账): nodeKey={}, actionCode={}, err={}", nodeKey, actionCode, e.getMessage());
            return Collections.emptyMap();
        }
    }

    /**
     * 在线沙箱试算单条动作配置（不落库、不写审计台账）
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> testHookItem(Map<String, Object> hookConfig, Map<String, Object> vars, boolean dryRunExecute) {
        Map<String, Object> out = new LinkedHashMap<>();
        if (hookConfig == null) {
            out.put("conditionMatched", false);
            out.put("error", "动作配置不能为空");
            return out;
        }
        Map<String, Object> safeVars = vars != null ? new HashMap<>(vars) : new HashMap<>();
        Object rawConds = hookConfig.get("conditions");
        boolean condMatched = true;
        if (rawConds instanceof List && !((List<?>) rawConds).isEmpty()) {
            String logic = hookConfig.get("conditionLogic") != null ? String.valueOf(hookConfig.get("conditionLogic")) : "AND";
            condMatched = BpmRuleConditionEvaluator.evaluate((List<?>) rawConds, logic, safeVars);
        }
        out.put("conditionMatched", condMatched);
        Map<String, Object> resolvedParams = resolveHookParams(hookConfig, safeVars, null);
        out.put("resolvedParams", resolvedParams);
        if (!condMatched) {
            out.put("skipped", true);
            out.put("message", "未命中触发条件，运行时将自动跳过此动作");
            return out;
        }
        String actionCode = hookConfig.get("actionCode") != null ? String.valueOf(hookConfig.get("actionCode")) : "datasource";
        if (bpmBuiltinActionExecutor != null && bpmBuiltinActionExecutor.supports(actionCode)) {
            Map<String, Object> builtinRes = bpmBuiltinActionExecutor.execute(actionCode, hookConfig, safeVars, null, true);
            out.put("executed", true);
            out.put("result", builtinRes);
            return out;
        }
        if (!dryRunExecute) {
            out.put("executed", false);
            out.put("message", "条件已命中且参数映射完成（安全模式下未实际调用外部服务，勾选「真实试跑」可触发真实调用）");
            return out;
        }
        try {
            BpmTriggerActionHandler matched = findHandler(actionCode);
            if (matched == null) {
                out.put("executed", false);
                out.put("error", "未找到动作处理器: " + actionCode);
                return out;
            }
            NodeModel mockNode = new NodeModel();
            mockNode.setNodeKey("sandbox_test");
            mockNode.setNodeName("在线试算");
            Map<String, String> audit = matched.executeWithAudit(mockNode, null, hookConfig, resolvedParams);
            out.put("executed", true);
            out.put("result", audit);
        } catch (Exception e) {
            out.put("executed", false);
            out.put("error", e.getMessage());
        }
        return out;
    }

    @SuppressWarnings("unchecked")
    private void applyHookOutputMapping(Map<String, Object> hookConfig, Map<String, Object> respMap,
                                        Map<String, Object> vars, Long instanceId) {
        if (hookConfig == null || respMap == null || respMap.isEmpty()) {
            return;
        }
        Object rawOut = hookConfig.get("outputMapping");
        Map<String, Object> updates = new LinkedHashMap<>();
        if (rawOut instanceof Map) {
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) rawOut).entrySet()) {
                String srcKey = String.valueOf(entry.getKey());
                String dstKey = String.valueOf(entry.getValue());
                if (respMap.containsKey(srcKey) && CharSequenceUtil.isNotBlank(dstKey)) {
                    updates.put(dstKey, respMap.get(srcKey));
                }
            }
        } else if (rawOut instanceof List) {
            for (Object itemObj : (List<?>) rawOut) {
                if (!(itemObj instanceof Map)) continue;
                Map<String, Object> row = (Map<String, Object>) itemObj;
                String srcKey = row.get("sourceKey") != null ? String.valueOf(row.get("sourceKey")) : null;
                String dstKey = row.get("targetField") != null ? String.valueOf(row.get("targetField")) : null;
                if (CharSequenceUtil.isNotBlank(srcKey) && CharSequenceUtil.isNotBlank(dstKey) && respMap.containsKey(srcKey)) {
                    updates.put(dstKey, respMap.get(srcKey));
                }
            }
        }
        if (updates.isEmpty()) {
            return;
        }
        if (vars != null) {
            vars.putAll(updates);
        }
        if (instanceId != null && bpmInstanceDao != null) {
            BpmInstance instance = bpmInstanceDao.selectById(instanceId);
            if (instance != null) {
                instance.putAllVariable(updates);
                BpmInstance patch = new BpmInstance();
                patch.setId(instance.getId());
                patch.setVariable(instance.getVariable());
                bpmInstanceDao.updateById(patch);
            }
        }
        syncFormFields(instanceId, updates);
    }

    /**
     * 将字段赋值/接口出参同步回写到表单实例数据（sy_bpm_process_form.content.formData），保证审批详情页与流程变量一致
     */
    @SuppressWarnings("unchecked")
    private void syncFormFields(Long instanceId, Map<String, Object> updates) {
        if (instanceId == null || updates == null || updates.isEmpty() || bpmProcessFormExtMapper == null) {
            return;
        }
        try {
            BpmProcessForm form = bpmProcessFormExtMapper.selectOne(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmProcessForm>()
                            .eq(BpmProcessForm::getInstanceId, instanceId)
                            .last("LIMIT 1"));
            if (form == null || CharSequenceUtil.isBlank(form.getContent())) {
                return;
            }
            Map<String, Object> contentMap = JsonUtils.parseObject(form.getContent(), Map.class);
            if (contentMap == null || !(contentMap.get("formData") instanceof Map)) {
                return;
            }
            Map<String, Object> formData = (Map<String, Object>) contentMap.get("formData");
            for (Map.Entry<String, Object> entry : updates.entrySet()) {
                String k = entry.getKey();
                Object v = entry.getValue();
                Object existing = formData.get(k);
                if (existing instanceof Map && ((Map<?, ?>) existing).containsKey("value")) {
                    ((Map<String, Object>) existing).put("value", v);
                } else {
                    formData.put(k, v);
                }
            }
            BpmProcessForm patch = new BpmProcessForm();
            patch.setId(form.getId());
            patch.setContent(JsonUtils.toJsonString(contentMap));
            bpmProcessFormExtMapper.updateById(patch);
        } catch (Exception e) {
            log.warn("[FlowTaskTrigger] 同步回写表单数据失败, instanceId={}", instanceId, e);
        }
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> resolveHookParams(Map<String, Object> hookConfig, Map<String, Object> vars, Long instanceId) {
        Map<String, Object> resolved = new HashMap<>();
        if (vars != null) {
            resolved.putAll(vars);
        }
        if (instanceId != null) {
            resolved.putIfAbsent("instanceId", instanceId);
        }
        if (hookConfig == null) return resolved;
        Object rawMappings = hookConfig.get("paramMappings");
        if (rawMappings instanceof List) {
            for (Object itemObj : (List<?>) rawMappings) {
                if (!(itemObj instanceof Map)) continue;
                Map<String, Object> row = (Map<String, Object>) itemObj;
                String targetKey = row.get("targetKey") != null ? String.valueOf(row.get("targetKey")) : null;
                if (CharSequenceUtil.isBlank(targetKey)) continue;
                String sourceType = row.get("sourceType") != null ? String.valueOf(row.get("sourceType")) : "fixed";
                Object sourceValue = row.get("sourceValue");
                if ("formField".equals(sourceType) && vars != null && sourceValue != null) {
                    resolved.put(targetKey, vars.get(String.valueOf(sourceValue)));
                } else if ("systemVar".equals(sourceType) && vars != null && sourceValue != null) {
                    resolved.put(targetKey, vars.get(String.valueOf(sourceValue)));
                } else {
                    resolved.put(targetKey, sourceValue);
                }
            }
        }
        return resolved;
    }

    @SuppressWarnings("unchecked")
    private void applyOutputMapping(Map<String, Object> triggerConfig, Map<String, String> audit, Execution execution) {
        if (triggerConfig == null || audit == null || execution == null) return;
        Object rawOut = triggerConfig.get("outputMapping");
        String body = audit.get("body");
        if (!(rawOut instanceof Map) || CharSequenceUtil.isBlank(body) || !body.trim().startsWith("{")) return;
        Map<String, Object> respMap = JsonUtils.parseObject(body, Map.class);
        if (respMap == null) return;
        Map<String, Object> args = execution.getArgs();
        if (args == null) {
            args = new HashMap<>();
            execution.setArgs(args);
        }
        for (Map.Entry<?, ?> entry : ((Map<?, ?>) rawOut).entrySet()) {
            String srcKey = String.valueOf(entry.getKey());
            String dstKey = String.valueOf(entry.getValue());
            if (respMap.containsKey(srcKey) && CharSequenceUtil.isNotBlank(dstKey)) {
                args.put(dstKey, respMap.get(srcKey));
            }
        }
    }

    private BpmTriggerActionHandler findHandler(String actionCode) {
        if (CharSequenceUtil.isBlank(actionCode)) {
            return null;
        }
        if (actionHandlers != null) {
            BpmTriggerActionHandler handler = actionHandlers.stream()
                    .filter(h -> actionCode.equals(h.getActionCode()))
                    .findFirst()
                    .orElse(null);
            if (handler != null) {
                return handler;
            }
        }
        BpmActionTarget target = dynamicActions.get(actionCode);
        if (target == null) {
            return null;
        }
        return new BpmTriggerActionHandler() {
            @Override
            public String getActionCode() {
                return actionCode;
            }
            @Override
            public String getActionName() {
                return target.meta.name();
            }
            @Override
            public String getDescription() {
                return target.meta.description();
            }
            @Override
            public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
                executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
            }
            @Override
            public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
                Object res;
                if (target.method.getParameterCount() == 1 && Map.class.isAssignableFrom(target.method.getParameterTypes()[0])) {
                    res = ReflectionUtils.invokeMethod(target.method, target.bean, resolvedParams);
                } else {
                    res = ReflectionUtils.invokeMethod(target.method, target.bean);
                }
                Map<String, String> audit = new HashMap<>(4);
                audit.put("status", "OK");
                audit.put("body", res != null ? JsonUtils.toJsonString(res) : "");
                return audit;
            }
        };
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> resolveParamMappings(Map<String, Object> triggerConfig, Execution execution) {
        Map<String, Object> resolved = new HashMap<>();
        Object rawMappings = triggerConfig.get("paramMappings");
        if (!(rawMappings instanceof List)) {
            return resolved;
        }
        Map<String, Object> formArgs = execution.getArgs();
        for (Object itemObj : (List<?>) rawMappings) {
            if (!(itemObj instanceof Map)) {
                continue;
            }
            Map<String, Object> row = (Map<String, Object>) itemObj;
            String targetKey = row.get("targetKey") != null ? String.valueOf(row.get("targetKey")) : null;
            if (CharSequenceUtil.isBlank(targetKey)) {
                continue;
            }
            String sourceType = row.get("sourceType") != null ? String.valueOf(row.get("sourceType")) : "fixed";
            Object sourceValue = row.get("sourceValue");
            if ("formField".equals(sourceType) && formArgs != null && sourceValue != null) {
                resolved.put(targetKey, formArgs.get(String.valueOf(sourceValue)));
            } else if ("systemVar".equals(sourceType) && sourceValue != null) {
                String varKey = String.valueOf(sourceValue);
                if ("instanceId".equals(varKey) && execution.getBpmInstance() != null) {
                    resolved.put(targetKey, execution.getBpmInstance().getId());
                } else if ("startUserId".equals(varKey) && execution.getBpmCreator() != null) {
                    resolved.put(targetKey, execution.getBpmCreator().getCreateId());
                } else if ("startUserName".equals(varKey) && execution.getBpmCreator() != null) {
                    resolved.put(targetKey, execution.getBpmCreator().getCreateBy());
                }
            } else {
                resolved.put(targetKey, sourceValue);
            }
        }
        return resolved;
    }
}
