package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.http.HttpResponse;
import cn.hutool.http.HttpUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.common.core.BpmTriggerArgs;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.TaskTrigger;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.BpmBusinessTriggerArgs;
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
import com.shengyu.framework.bpm.core.datasource.BpmHttpSecurityGuard;
import com.shengyu.framework.bpm.core.hook.BpmAction;
import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.ApplicationContext;
import org.springframework.context.annotation.Lazy;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.util.ReflectionUtils;

import jakarta.annotation.PostConstruct;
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
public class BpmTaskTrigger implements TaskTrigger {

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
    private BpmEngine bpmEngine;

    @Autowired(required = false)
    private ApplicationContext applicationContext;

    @Autowired(required = false)
    private BpmBuiltinActionExecutor bpmBuiltinActionExecutor;

    @Autowired(required = false)
    private BpmInstanceDao bpmInstanceDao;

    @Autowired(required = false)
    private BpmProcessFormExtMapper bpmProcessFormExtMapper;

    @Autowired(required = false)
    private ObjectProvider<PlatformTransactionManager> transactionManagerProvider;

    /**
     * 外呼域名白名单（逗号分隔，支持 *.example.com）；为空时默认禁止内网/回环/保留地址
     */
    @Value("${shengyu.bpm.security.http-allowed-domains:}")
    private String httpAllowedDomains;

    /**
     * 触发器最大自动重试次数，达到上限后标记为彻底失败(3)，可在监控中人工重放
     */
    @Value("${shengyu.bpm.trigger.max-retry:5}")
    private int maxRetry = 5;

    /**
     * Outbox PENDING 记录被补偿扫描的静默阈值（毫秒），避免与正在执行的异步线程重复执行
     */
    private static final long OUTBOX_STALE_MS = 180_000L;

    private final Map<String, BpmActionTarget> dynamicActions = new ConcurrentHashMap<>();

    private static class BpmActionTarget {
        final String beanName;
        final Object bean;
        final Method method;
        final BpmAction meta;
        BpmActionTarget(String beanName, Object bean, Method method, BpmAction meta) {
            this.beanName = beanName;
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
                        dynamicActions.put(ann.code(), new BpmActionTarget(beanName, bean, m, ann));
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

    /**
     * 列出可通过 spring_bean 动作直接调用的方法级动作（@BpmAction），
     * 让运维在下拉框中直接选到「真实可用」的 Bean 与方法，而不是只能凭经验手填。
     */
    public List<Map<String, Object>> listBeanActionMetas() {
        List<Map<String, Object>> list = new ArrayList<>();
        Map<String, Map<String, Object>> merged = new java.util.LinkedHashMap<>();
        dynamicActions.forEach((code, target) -> {
            String beanName = target.beanName;
            Map<String, Object> item = merged.computeIfAbsent(beanName, k -> {
                Map<String, Object> m = new HashMap<>(8);
                m.put("beanName", k);
                m.put("label", k + " (" + target.bean.getClass().getSimpleName() + ")");
                m.put("methods", new ArrayList<String>());
                return m;
            });
            @SuppressWarnings("unchecked")
            List<String> methods = (List<String>) item.get("methods");
            if (!methods.contains(target.method.getName())) {
                methods.add(target.method.getName());
            }
        });
        list.addAll(merged.values());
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
        log.info("[BpmTaskTrigger] 触发节点={}, execMode={}, tenantId={}", nodeModel.getNodeName(), execMode, tenantId);

        // Outbox：异步模式先同步落一条 PENDING(0) 日志，进程重启/锁冲突后可被定时任务补偿扫描，不丢失触发
        OutboxPrepareResult prepared = prepareOutboxLog(nodeModel, execution, extendConfig);
        BpmTriggerLog outboxRecord = prepared != null ? prepared.record : null;
        if (prepared != null && prepared.skipDuplicate) {
            if (prepared.finishDuplicate) {
                log.info("[BpmTaskTrigger] 幂等命中（已成功执行），跳过重复触发并推进节点, logId={}, idempotentKey={}",
                        outboxRecord.getId(), outboxRecord.getIdempotentKey());
                if (finish != null) {
                    finish.apply(execution);
                }
            } else {
                log.info("[BpmTaskTrigger] 幂等命中（执行中），跳过重复触发, logId={}, idempotentKey={}",
                        outboxRecord.getId(), outboxRecord.getIdempotentKey());
            }
            return true;
        }
        if ("sync".equalsIgnoreCase(execMode)) {
            doInvokeAndFinish(nodeModel, execution, finish, outboxRecord);
            return true;
        }
        CompletableFuture.runAsync(() -> runWithContext(nodeModel, execution, finish, tenantId, loginUser, outboxRecord))
                .exceptionally(ex -> {
                    log.error("[BpmTaskTrigger] 异步执行未捕获异常, logId={}",
                            outboxRecord != null ? outboxRecord.getId() : null, ex);
                    Runnable fallback = () -> {
                        try {
                            if (outboxRecord != null) {
                                markLogFailure(outboxRecord,
                                        ex instanceof Exception ? (Exception) ex : new IllegalStateException(ex),
                                        System.currentTimeMillis(), false);
                            }
                            if (finish != null) {
                                finish.apply(execution);
                            }
                        } catch (Exception ignore) {
                            log.error("[BpmTaskTrigger] 异步异常兜底处理失败, logId={}",
                                    outboxRecord != null ? outboxRecord.getId() : null, ignore);
                        }
                    };
                    if (tenantId != null) {
                        TenantUtils.execute(tenantId, fallback);
                    } else {
                        fallback.run();
                    }
                    return null;
                });
        return true;
    }

    /**
     * Outbox 预处理：落 PENDING 日志并做幂等判断。
     * 返回 null 表示无日志 Mapper（单测/未装配），退化为原有内联执行逻辑。
     */
    @SuppressWarnings("unchecked")
    private OutboxPrepareResult prepareOutboxLog(NodeModel nodeModel, Execution execution, Map<String, Object> extendConfig) {
        if (bpmTriggerLogMapper == null) {
            return null;
        }
        Object rawTriggerConfig = extendConfig != null ? extendConfig.get("triggerConfig") : null;
        Map<String, Object> triggerConfig = rawTriggerConfig instanceof Map
                ? (Map<String, Object>) rawTriggerConfig
                : null;
        String actionCode = triggerConfig != null && triggerConfig.get("actionCode") != null
                ? String.valueOf(triggerConfig.get("actionCode"))
                : "http_webhook";
        Map<String, Object> resolvedParams = triggerConfig != null
                ? resolveParamMappings(triggerConfig, execution)
                : new HashMap<>();
        Long instanceId = execution != null && execution.getBpmInstance() != null ? execution.getBpmInstance().getId() : null;
        Long taskId = execution != null && execution.getBpmTask() != null ? execution.getBpmTask().getId() : null;
        String nodeKey = nodeModel.getNodeKey();
        String idempotentKey = buildIdempotentKey(instanceId, nodeKey, taskId);

        // 幂等检查：同一 instanceId+nodeKey+taskId 只执行一次
        if (CharSequenceUtil.isNotBlank(idempotentKey)) {
            try {
                BpmTriggerLog existing = bpmTriggerLogMapper.selectOne(new LambdaQueryWrapper<BpmTriggerLog>()
                        .eq(BpmTriggerLog::getIdempotentKey, idempotentKey)
                        .last("LIMIT 1"));
                if (existing != null) {
                    Integer status = existing.getExecStatus();
                    OutboxPrepareResult result = new OutboxPrepareResult(existing);
                    if (Objects.equals(1, status)) {
                        result.skipDuplicate = true;
                        result.finishDuplicate = true;
                    } else if (Objects.equals(0, status)) {
                        result.skipDuplicate = true;
                    } else {
                        // 之前失败（2/3）：复用同一条日志重试，不重复插入
                        result.skipDuplicate = false;
                    }
                    return result;
                }
            } catch (Exception e) {
                // 旧库尚未加 idempotent_key 列时降级为不启用幂等，不阻断主流程
                log.warn("[BpmTaskTrigger] 幂等查询失败，降级为无幂等执行: {}", e.getMessage());
            }
        }

        BpmTriggerLog record = new BpmTriggerLog();
        record.setInstanceId(instanceId);
        record.setTaskId(taskId);
        record.setNodeKey(nodeKey);
        record.setNodeName(nodeModel.getNodeName());
        record.setActionCode(actionCode);
        record.setIdempotentKey(idempotentKey);
        record.setTraceId(BpmTraceUtils.currentTraceId());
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
        try {
            bpmTriggerLogMapper.insert(record);
            return new OutboxPrepareResult(record);
        } catch (DuplicateKeyException dup) {
            // 并发重复投递：唯一索引兜底，回查已存在记录按幂等处理
            log.info("[BpmTaskTrigger] 幂等键冲突，按重复投递处理, idempotentKey={}", idempotentKey);
            try {
                BpmTriggerLog existing = bpmTriggerLogMapper.selectOne(new LambdaQueryWrapper<BpmTriggerLog>()
                        .eq(BpmTriggerLog::getIdempotentKey, idempotentKey)
                        .last("LIMIT 1"));
                if (existing != null) {
                    OutboxPrepareResult result = new OutboxPrepareResult(existing);
                    result.skipDuplicate = true;
                    result.finishDuplicate = Objects.equals(1, existing.getExecStatus());
                    return result;
                }
            } catch (Exception ignored) {
            }
            return null;
        }
    }

    private String buildIdempotentKey(Long instanceId, String nodeKey, Long taskId) {
        if (instanceId == null || CharSequenceUtil.isBlank(nodeKey)) {
            return null;
        }
        String key = instanceId + ":" + nodeKey + ":" + (taskId != null ? taskId : 0L);
        return key.length() > 128 ? key.substring(0, 128) : key;
    }

    private static class OutboxPrepareResult {
        final BpmTriggerLog record;
        boolean skipDuplicate;
        boolean finishDuplicate;

        OutboxPrepareResult(BpmTriggerLog record) {
            this.record = record;
        }
    }

    private void runWithContext(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish,
                                Long tenantId, LoginUser loginUser, BpmTriggerLog outboxRecord) {
        Runnable task = () -> {
            org.springframework.security.core.Authentication previousAuth =
                    org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication();
            try {
                if (loginUser != null) {
                    org.springframework.security.authentication.UsernamePasswordAuthenticationToken auth =
                            new org.springframework.security.authentication.UsernamePasswordAuthenticationToken(
                                    loginUser, null, java.util.Collections.emptyList());
                    org.springframework.security.core.context.SecurityContextHolder.getContext().setAuthentication(auth);
                }
                asyncExec(nodeModel, execution, finish, outboxRecord);
            } finally {
                if (previousAuth != null) {
                    org.springframework.security.core.context.SecurityContextHolder.getContext().setAuthentication(previousAuth);
                } else {
                    org.springframework.security.core.context.SecurityContextHolder.clearContext();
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
        asyncExec(nodeModel, execution, finish, null);
    }

    public void asyncExec(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish,
                          BpmTriggerLog outboxRecord) {
        BpmTask bpmTask = execution.getBpmTask();
        if (bpmTask == null || bpmTask.getId() == null) {
            // 不能静默 return：否则 Outbox PENDING 永远悬挂且流程节点不推进
            log.warn("[BpmTaskTrigger] 执行上下文缺少任务, 标记失败并推进节点, logId={}",
                    outboxRecord != null ? outboxRecord.getId() : null);
            if (outboxRecord != null) {
                markLogFailure(outboxRecord, new IllegalStateException("触发器执行上下文缺少任务"), System.currentTimeMillis(), false);
            }
            if (finish != null) {
                finish.apply(execution);
            }
            return;
        }
        Long taskId = bpmTask.getId();
        if (redissonClient != null) {
            RLock rLock = redissonClient.getLock("bpm:trigger:task:" + taskId);
            boolean locked = false;
            try {
                locked = rLock.tryLock(0, 60, TimeUnit.SECONDS);
                if (!locked) {
                    // 锁冲突不丢弃：PENDING 日志保留，由定时任务补偿扫描重新执行
                    log.warn("[BpmTaskTrigger] 触发器任务锁冲突，保留 PENDING 由 Outbox 补偿, taskId={}, logId={}",
                            taskId, outboxRecord != null ? outboxRecord.getId() : null);
                    return;
                }
                doInvokeAndFinish(nodeModel, execution, finish, outboxRecord);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                log.error("[BpmTaskTrigger] 获取分布式锁被中断, taskId={}", taskId, e);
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
                doInvokeAndFinish(nodeModel, execution, finish, outboxRecord);
            } finally {
                localLock.unlock();
                fallbackLocks.remove(taskId, localLock);
            }
        } else {
            log.warn("[BpmTaskTrigger] 触发器任务本地锁冲突，保留 PENDING 由 Outbox 补偿, taskId={}, logId={}",
                    taskId, outboxRecord != null ? outboxRecord.getId() : null);
        }
    }

    @SuppressWarnings("unchecked")
    private void doInvokeAndFinish(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish,
                                   BpmTriggerLog outboxRecord) {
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

        BpmTriggerLog logRecord = outboxRecord != null ? outboxRecord
                : initTriggerLog(nodeModel, execution, triggerConfig, actionCode, resolvedParams, extendConfig);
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
                    BpmTriggerArgs flowTriggerArgs = JsonUtils.parseObject(args, BpmTriggerArgs.class);
                    if (flowTriggerArgs != null && CharSequenceUtil.isNotBlank(flowTriggerArgs.getUrl())) {
                        BpmHttpSecurityGuard.checkUrl(flowTriggerArgs.getUrl(), httpAllowedDomains);
                        BpmBusinessTriggerArgs payload = new BpmBusinessTriggerArgs();
                        payload.setFlowTriggerArgs(flowTriggerArgs);
                        payload.setBpmInstance(execution.getBpmInstance());
                        payload.setBpmTask(execution.getBpmTask());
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
            log.error("[BpmTaskTrigger] 执行异常, taskId={}", execution.getBpmTask().getId(), e);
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
     * Outbox 补偿：对长时间停留在 PENDING(0) 的触发器日志重新执行（进程重启/锁冲突/执行中断场景）
     */
    public boolean recoverPendingTriggerLog(BpmTriggerLog logRecord) {
        if (logRecord == null || bpmTriggerLogMapper == null) {
            return false;
        }
        if (CharSequenceUtil.isBlank(logRecord.getTriggerConfigJson()) && CharSequenceUtil.isBlank(logRecord.getResolvedParamsJson())) {
            // 旧版 args 触发器没有保存结构化配置，无法安全补偿，标记彻底失败待人工处理
            logRecord.setExecStatus(3);
            logRecord.setErrorMsg("旧版触发器缺少结构化配置快照，无法自动补偿，请人工重试");
            bpmTriggerLogMapper.updateById(logRecord);
            return false;
        }
        log.info("[BpmTaskTrigger] Outbox 补偿执行 PENDING 日志, logId={}, idempotentKey={}",
                logRecord.getId(), logRecord.getIdempotentKey());
        return retryTriggerLog(logRecord);
    }

    /**
     * 判断 PENDING 日志是否已超过静默阈值（供定时任务筛选）
     */
    public boolean isOutboxStale(BpmTriggerLog logRecord, long nowMs) {
        if (logRecord == null || logRecord.getCreateTime() == null) {
            return true;
        }
        long createMs = logRecord.getCreateTime().atZone(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli();
        return nowMs - createMs >= OUTBOX_STALE_MS;
    }

    /**
     * 对失败的触发器审计记录进行补偿重试（供定时退避任务与人工一键重试共用）
     */
    @SuppressWarnings("unchecked")
    public boolean retryTriggerLog(BpmTriggerLog logRecord) {
        if (logRecord == null || bpmTriggerLogMapper == null) {
            return false;
        }
        // 重试/补偿保留原始 traceId，保证与首次执行记录可串联；旧数据无 traceId 时生成新的
        if (CharSequenceUtil.isBlank(logRecord.getTraceId())) {
            BpmTraceUtils.clear();
            logRecord.setTraceId(BpmTraceUtils.currentTraceId());
        } else {
            BpmTraceUtils.bind(logRecord.getTraceId());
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

            // 仅当关联的待办确实是“触发器节点任务”时才自动推进；
            // 前置处理器/后置处理器失败重试时 taskId 指向的是审批任务，绝不能把审批任务当作触发器任务自动执行（否则等同于自动同意）。
            if (logRecord.getTaskId() != null && bpmTaskExtMapper != null && bpmEngine != null) {
                BpmTask pendingTask = bpmTaskExtMapper.selectById(logRecord.getTaskId());
                boolean isTriggerTask = pendingTask != null
                        && (PerformType.trigger.eq(pendingTask.getPerformType()) || TaskType.trigger.eq(pendingTask.getTaskType()));
                if (isTriggerTask) {
                    String tenantStr = logRecord.getTenantId() != null ? String.valueOf(logRecord.getTenantId()) : "1";
                    bpmEngine.executeTask(pendingTask.getId(), BpmCreator.of(tenantStr, "0", "触发器补偿重试"), null, false);
                } else if (pendingTask != null) {
                    log.info("[BpmTaskTrigger] 重试成功仅重放动作，不推进非触发器任务, logId={}, taskId={}, taskType={}, performType={}",
                            logRecord.getId(), pendingTask.getId(), pendingTask.getTaskType(), pendingTask.getPerformType());
                }
            }
            return true;
        } catch (Exception e) {
            int nextRetry = currentRetry + 1;
            int maxAttempts = maxRetry <= 0 ? 5 : maxRetry;
            logRecord.setRetryCount(nextRetry);
            logRecord.setDurationMs((int) (System.currentTimeMillis() - startMs));
            logRecord.setErrorMsg(truncateError(e));
            if (nextRetry >= maxAttempts) {
                // 达到最大重试次数：标记死信(3)，不再自动扫描，等待人工在监控中重放
                logRecord.setExecStatus(3);
                logRecord.setNextRetryTime(null);
                log.warn("[BpmTaskTrigger] 触发器达到最大重试次数进入死信, logId={}, retryCount={}, err={}",
                        logRecord.getId(), nextRetry, e.getMessage());
            } else {
                logRecord.setExecStatus(2);
                // 指数退避：60s / 120s / 240s / 480s ...，单次最长 30 分钟
                long delayMs = Math.min(60_000L * (1L << Math.min(nextRetry - 1, 5)), 1_800_000L);
                logRecord.setNextRetryTime(new Date(System.currentTimeMillis() + delayMs));
                log.warn("[BpmTaskTrigger] 触发器重试失败, logId={}, retryCount={}, nextRetryInMs={}, err={}",
                        logRecord.getId(), nextRetry, delayMs, e.getMessage());
            }
            bpmTriggerLogMapper.updateById(logRecord);
            return false;
        } finally {
            BpmTraceUtils.clear();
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
        record.setIdempotentKey(buildIdempotentKey(record.getInstanceId(), nodeModel.getNodeKey(), record.getTaskId()));
        record.setTraceId(BpmTraceUtils.currentTraceId());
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
            logRecord.setTraceId(BpmTraceUtils.currentTraceId());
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
            Map<String, String> audit = executeHookActionIsolated(matched, mockNode, hookConfig, resolvedParams, throwOnFailure);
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
            log.warn("[BpmTaskTrigger] Hook 执行失败(已记入重试台账): nodeKey={}, actionCode={}, err={}", nodeKey, actionCode, e.getMessage());
            return Collections.emptyMap();
        }
    }

    /**
     * 非强拦截（throwOnFailure=false）模式下使用 REQUIRES_NEW 独立事务执行 Hook：
     * 避免内层 @Transactional 动作抛出异常将外层流程主事务标记为 rollback-only，
     * 导致外层捕获异常后仍报 UnexpectedRollbackException（“系统异常”）。
     */
    private Map<String, String> executeHookActionIsolated(BpmTriggerActionHandler handler,
                                                          NodeModel mockNode,
                                                          Map<String, Object> hookConfig,
                                                          Map<String, Object> resolvedParams,
                                                          boolean throwOnFailure) {
        if (throwOnFailure || !TransactionSynchronizationManager.isActualTransactionActive()) {
            return handler.executeWithAudit(mockNode, null, hookConfig, resolvedParams);
        }
        PlatformTransactionManager txManager = transactionManagerProvider != null
                ? transactionManagerProvider.getIfAvailable()
                : null;
        if (txManager == null) {
            return handler.executeWithAudit(mockNode, null, hookConfig, resolvedParams);
        }
        TransactionTemplate tpl = new TransactionTemplate(txManager);
        tpl.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        return tpl.execute(status -> handler.executeWithAudit(mockNode, null, hookConfig, resolvedParams));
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
            Map<String, String> audit = executeHookActionIsolated(matched, mockNode, hookConfig, resolvedParams, throwOnFailure);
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
            log.warn("[BpmTaskTrigger] 同步回写表单数据失败, instanceId={}", instanceId, e);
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
    private Map<String, Object> loadPersistedFormData(Long instanceId) {
        if (instanceId == null || bpmProcessFormExtMapper == null) {
            return null;
        }
        try {
            BpmProcessForm form = bpmProcessFormExtMapper.selectOne(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmProcessForm>()
                            .eq(BpmProcessForm::getInstanceId, instanceId)
                            .last("LIMIT 1"));
            if (form == null || CharSequenceUtil.isBlank(form.getContent())) {
                return null;
            }
            Map<String, Object> contentMap = JsonUtils.parseObject(form.getContent(), Map.class);
            if (contentMap != null && contentMap.get("formData") instanceof Map) {
                return (Map<String, Object>) contentMap.get("formData");
            }
        } catch (Exception e) {
            log.warn("[BpmTaskTrigger] 读取实例表单数据失败, instanceId={}", instanceId, e);
        }
        return null;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> resolveParamMappings(Map<String, Object> triggerConfig, Execution execution) {
        Map<String, Object> resolved = new HashMap<>();
        Object rawMappings = triggerConfig.get("paramMappings");
        if (!(rawMappings instanceof List)) {
            return resolved;
        }
        Map<String, Object> formArgs = execution.getArgs();
        Map<String, Object> instanceVars = null;
        if (execution.getBpmInstance() != null && CharSequenceUtil.isNotBlank(execution.getBpmInstance().getVariable())) {
            try {
                instanceVars = JsonUtils.parseObject(execution.getBpmInstance().getVariable(), Map.class);
            } catch (Exception ignored) {
                // ignore malformed variable JSON
            }
        }
        Map<String, Object> persistedFormData = null;
        boolean loadedPersistedForm = false;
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
            if ("formField".equals(sourceType) && sourceValue != null) {
                String fieldKey = String.valueOf(sourceValue);
                Object val = formArgs != null ? formArgs.get(fieldKey) : null;
                if (val == null && instanceVars != null) {
                    val = instanceVars.get(fieldKey);
                }
                if (val == null && !loadedPersistedForm && execution.getBpmInstance() != null) {
                    loadedPersistedForm = true;
                    persistedFormData = loadPersistedFormData(execution.getBpmInstance().getId());
                }
                if (val == null && persistedFormData != null) {
                    Object raw = persistedFormData.get(fieldKey);
                    if (raw instanceof Map && ((Map<?, ?>) raw).containsKey("value")) {
                        val = ((Map<?, ?>) raw).get("value");
                    } else {
                        val = raw;
                    }
                }
                resolved.put(targetKey, val);
            } else if ("systemVar".equals(sourceType) && sourceValue != null) {
                String varKey = String.valueOf(sourceValue);
                com.shengyu.framework.bpm.core.entity.BpmInstance inst = execution.getBpmInstance();
                if ("instanceId".equals(varKey) && inst != null) {
                    resolved.put(targetKey, inst.getId());
                } else if ("startUserId".equals(varKey)) {
                    String startUid = (inst != null && inst.getCreateId() != null)
                            ? inst.getCreateId()
                            : (execution.getBpmCreator() != null ? execution.getBpmCreator().getCreateId() : null);
                    if (startUid != null) {
                        resolved.put(targetKey, startUid);
                    }
                } else if ("startUserName".equals(varKey) || "startUserNickname".equals(varKey)) {
                    // 与 startUserName 等价的双命名（startUserNickname 与 ${sys.startUserNickname} 规范统一）
                    String startName = (inst != null && inst.getCreateBy() != null)
                            ? inst.getCreateBy()
                            : (execution.getBpmCreator() != null ? execution.getBpmCreator().getCreateBy() : null);
                    if (startName != null) {
                        resolved.put(targetKey, startName);
                    }
                }
            } else {
                resolved.put(targetKey, sourceValue);
            }
        }
        return resolved;
    }
}
