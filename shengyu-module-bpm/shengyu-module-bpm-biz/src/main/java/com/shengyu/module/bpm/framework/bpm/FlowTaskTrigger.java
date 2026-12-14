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
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmTriggerActionHandler;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Component;

import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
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

    @Override
    public boolean execute(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish) {
        Long tenantId = TenantContextHolder.getTenantId();
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        log.info("[FlowTaskTrigger] 触发节点={}, tenantId={}", nodeModel.getNodeName(), tenantId);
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

    private BpmTriggerActionHandler findHandler(String actionCode) {
        if (actionHandlers == null || CharSequenceUtil.isBlank(actionCode)) {
            return null;
        }
        return actionHandlers.stream()
                .filter(h -> actionCode.equals(h.getActionCode()))
                .findFirst()
                .orElse(null);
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
