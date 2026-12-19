package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.spring.adaptive.FlowJacksonHandler;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * W5 可靠性语义回归单测：
 * 1）Outbox：异步触发器先落 PENDING 日志，重复投递幂等跳过；
 * 2）失败指数退避与死信；PENDING 补偿重放并推进触发器任务；
 * 3）审批任务提交并发防护（同任务并发提交被拒，事务结束释放）；
 * 4）后置处理器统一入口支持 revoke/transfer/jump/appendNode 等动作类型。
 */
class BpmW5ReliabilityTest {

    private FlowTaskTrigger trigger;
    private BpmTriggerLogMapper logMapper;
    private BpmTaskExtMapper taskExtMapper;
    private BpmEngine engine;
    private AtomicBoolean handlerFails;

    @BeforeAll
    static void init() {
        BpmContext.setFlowJsonHandler(new FlowJacksonHandler());
        org.apache.ibatis.builder.MapperBuilderAssistant assistant = new org.apache.ibatis.builder.MapperBuilderAssistant(
                new com.baomidou.mybatisplus.core.MybatisConfiguration(), "");
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmTriggerLog.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmTask.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmHisInstance.class);
    }

    @BeforeEach
    void setUp() {
        trigger = new FlowTaskTrigger();
        logMapper = mock(BpmTriggerLogMapper.class);
        taskExtMapper = mock(BpmTaskExtMapper.class);
        engine = mock(BpmEngine.class);
        handlerFails = new AtomicBoolean(false);
        ReflectionTestUtils.setField(trigger, "bpmTriggerLogMapper", logMapper);
        ReflectionTestUtils.setField(trigger, "bpmTaskExtMapper", taskExtMapper);
        ReflectionTestUtils.setField(trigger, "bpmEngine", engine);
        ReflectionTestUtils.setField(trigger, "maxRetry", 3);
        ReflectionTestUtils.setField(trigger, "actionHandlers", Collections.singletonList(new BpmTriggerActionHandler() {
            @Override
            public String getActionCode() {
                return "http_webhook";
            }

            @Override
            public String getActionName() {
                return "mock";
            }

            @Override
            public String getDescription() {
                return "mock";
            }

            @Override
            public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig,
                                Map<String, Object> resolvedParams) {
            }

            @Override
            public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                        Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
                if (handlerFails.get()) {
                    throw new IllegalStateException("mock action failed");
                }
                Map<String, String> audit = new HashMap<>();
                audit.put("status", "200");
                audit.put("body", "ok");
                return audit;
            }
        }));
    }

    private NodeModel buildNode(String execMode) {
        NodeModel node = new NodeModel();
        node.setNodeKey("n_trigger");
        node.setNodeName("触发器节点");
        node.setType(7);
        Map<String, Object> triggerConfig = new HashMap<>();
        triggerConfig.put("actionCode", "http_webhook");
        triggerConfig.put("url", "http://example.com/hook");
        triggerConfig.put("execMode", execMode);
        Map<String, Object> extend = new HashMap<>();
        extend.put("triggerConfig", triggerConfig);
        node.setExtendConfig(extend);
        return node;
    }

    private Execution buildExecution(Long taskId) {
        BpmInstance instance = new BpmInstance();
        instance.setId(100L);
        BpmTask task = new BpmTask();
        task.setId(taskId);
        task.setInstanceId(100L);
        task.setTaskKey("n_trigger");
        Execution execution = new Execution(BpmCreator.of("1", "1", "tester"), new HashMap<>());
        execution.setBpmInstance(instance);
        execution.setBpmTask(task);
        return execution;
    }

    @Test
    void outboxShouldPersistPendingLogThenMarkSuccess() {
        when(logMapper.selectOne(any())).thenReturn(null);
        AtomicReference<BpmTriggerLog> inserted = new AtomicReference<>();
        AtomicReference<Integer> insertedStatus = new AtomicReference<>();
        AtomicReference<String> insertedKey = new AtomicReference<>();
        doAnswer(inv -> {
            BpmTriggerLog l = inv.getArgument(0);
            inserted.set(l);
            insertedStatus.set(l.getExecStatus());
            insertedKey.set(l.getIdempotentKey());
            return 1;
        }).when(logMapper).insert(any(BpmTriggerLog.class));
        AtomicBoolean finished = new AtomicBoolean(false);

        boolean result = trigger.execute(buildNode("sync"), buildExecution(500L), ex -> {
            finished.set(true);
            return true;
        });

        assertTrue(result);
        assertTrue(finished.get(), "节点应被推进");
        assertNotNull(inserted.get(), "Outbox 应先落日志");
        assertEquals(0, insertedStatus.get(), "落库时为 PENDING");
        assertEquals("100:n_trigger:500", insertedKey.get());
        verify(logMapper, times(1)).updateById(argThat((BpmTriggerLog l) -> l.getExecStatus() == 1));
    }

    @Test
    void outboxAsyncShouldAlsoPersistPendingBeforeRunning() throws Exception {
        when(logMapper.selectOne(any())).thenReturn(null);
        CountDownLatch latch = new CountDownLatch(1);
        AtomicReference<Integer> insertedStatus = new AtomicReference<>();
        doAnswer(inv -> {
            BpmTriggerLog l = inv.getArgument(0);
            insertedStatus.set(l.getExecStatus());
            return 1;
        }).when(logMapper).insert(any(BpmTriggerLog.class));

        trigger.execute(buildNode("async"), buildExecution(501L), ex -> {
            latch.countDown();
            return true;
        });
        assertTrue(latch.await(5, TimeUnit.SECONDS), "异步触发器应执行完成");
        assertEquals(0, insertedStatus.get(), "异步执行前已同步落 PENDING 日志");
        verify(logMapper, timeout(2000)).updateById(argThat((BpmTriggerLog l) -> l.getExecStatus() == 1));
    }

    @Test
    void duplicateDeliveredTriggerShouldSkipActionAndFinishOnce() {
        BpmTriggerLog existing = new BpmTriggerLog();
        existing.setId(9L);
        existing.setExecStatus(1);
        existing.setIdempotentKey("100:n_trigger:502");
        when(logMapper.selectOne(any())).thenReturn(existing);
        AtomicBoolean finished = new AtomicBoolean(false);

        trigger.execute(buildNode("sync"), buildExecution(502L), ex -> {
            finished.set(true);
            return true;
        });

        assertTrue(finished.get(), "已成功执行的重复投递直接推进节点");
        verify(logMapper, never()).insert(any(BpmTriggerLog.class));
        verify(logMapper, never()).updateById(any(BpmTriggerLog.class));
    }

    @Test
    void inFlightDuplicateShouldSkipWithoutAdvancing() {
        BpmTriggerLog existing = new BpmTriggerLog();
        existing.setId(10L);
        existing.setExecStatus(0);
        when(logMapper.selectOne(any())).thenReturn(existing);
        AtomicBoolean finished = new AtomicBoolean(false);

        trigger.execute(buildNode("sync"), buildExecution(503L), ex -> {
            finished.set(true);
            return true;
        });

        assertFalse(finished.get(), "执行中的重复投递不应重复推进节点");
        verify(logMapper, never()).insert(any(BpmTriggerLog.class));
    }

    @Test
    void pendingRecoveryShouldReplayActionAndAdvanceTriggerTask() {
        BpmTriggerLog pending = new BpmTriggerLog();
        pending.setId(20L);
        pending.setTenantId(1L);
        pending.setInstanceId(100L);
        pending.setTaskId(600L);
        pending.setNodeKey("n_trigger");
        pending.setNodeName("触发器节点");
        pending.setActionCode("http_webhook");
        pending.setExecStatus(0);
        pending.setRetryCount(0);
        pending.setTriggerConfigJson("{\"actionCode\":\"http_webhook\",\"url\":\"http://example.com/hook\"}");
        pending.setResolvedParamsJson("{}");
        BpmTask triggerTask = new BpmTask();
        triggerTask.setId(600L);
        triggerTask.setPerformType(PerformType.trigger.getValue());
        triggerTask.setTaskType(TaskType.trigger.getValue());
        when(taskExtMapper.selectById(600L)).thenReturn(triggerTask);

        boolean ok = trigger.recoverPendingTriggerLog(pending);

        assertTrue(ok);
        verify(logMapper, times(1)).updateById(argThat((BpmTriggerLog l) -> l.getExecStatus() == 1));
        verify(engine, times(1)).executeTask(eq(600L), any(BpmCreator.class), isNull(), eq(false));
    }

    @Test
    void legacyPendingWithoutSnapshotShouldGoDeadLetter() {
        BpmTriggerLog pending = new BpmTriggerLog();
        pending.setId(21L);
        pending.setExecStatus(0);
        assertFalse(trigger.recoverPendingTriggerLog(pending));
        verify(logMapper, times(1)).updateById(argThat((BpmTriggerLog l) -> l.getExecStatus() == 3));
    }

    @Test
    void retryShouldBackoffExponentiallyAndEnterDeadLetter() {
        handlerFails.set(true);
        BpmTriggerLog log = new BpmTriggerLog();
        log.setId(30L);
        log.setActionCode("http_webhook");
        log.setExecStatus(2);
        log.setRetryCount(0);
        log.setTriggerConfigJson("{\"actionCode\":\"http_webhook\"}");
        log.setResolvedParamsJson("{}");

        long before = System.currentTimeMillis();
        assertFalse(trigger.retryTriggerLog(log));
        assertEquals(1, log.getRetryCount());
        assertEquals(2, log.getExecStatus());
        long firstDelay = log.getNextRetryTime().getTime() - before;
        assertTrue(firstDelay >= 50_000L && firstDelay <= 70_000L, "首次退避约 60s, 实际=" + firstDelay);

        assertFalse(trigger.retryTriggerLog(log));
        assertEquals(2, log.getRetryCount());
        assertEquals(2, log.getExecStatus());
        long secondDelay = log.getNextRetryTime().getTime() - System.currentTimeMillis();
        assertTrue(secondDelay > 100_000L, "第二次退避约 120s, 实际=" + secondDelay);

        assertFalse(trigger.retryTriggerLog(log));
        assertEquals(3, log.getRetryCount());
        assertEquals(3, log.getExecStatus(), "达到最大重试次数进入死信");
        assertNull(log.getNextRetryTime());
    }

    @Test
    void outboxStaleDetectionShouldRespectThreshold() {
        BpmTriggerLog log = new BpmTriggerLog();
        log.setCreateTime(LocalDateTime.now().minusMinutes(5));
        assertTrue(trigger.isOutboxStale(log, System.currentTimeMillis()));
        log.setCreateTime(LocalDateTime.now());
        assertFalse(trigger.isOutboxStale(log, System.currentTimeMillis()));
    }

    @Test
    void submitGuardShouldRejectConcurrentSubmitAndReleaseAfterTransaction() throws Exception {
        BpmTaskSubmitGuard guard = new BpmTaskSubmitGuard();
        TransactionSynchronizationManager.initSynchronization();
        try {
            guard.acquire(700L);
            // 模拟另一个线程并发提交同一任务
            AtomicReference<Throwable> error = new AtomicReference<>();
            Thread other = new Thread(() -> {
                try {
                    guard.acquire(700L);
                } catch (Throwable t) {
                    error.set(t);
                }
            });
            other.start();
            other.join(3000);
            assertNotNull(error.get(), "并发提交应被拒绝");
            assertTrue(error.get() instanceof ServiceException);
            assertEquals(400, ((ServiceException) error.get()).getCode());
            assertTrue(error.get().getMessage().contains("正在处理中"));

            // 事务结束释放锁
            List<TransactionSynchronization> syncs = TransactionSynchronizationManager.getSynchronizations();
            syncs.forEach(s -> s.afterCompletion(TransactionSynchronization.STATUS_COMMITTED));
        } finally {
            TransactionSynchronizationManager.clearSynchronization();
        }
        assertDoesNotThrow(() -> guard.acquire(700L), "事务结束后可再次提交");
    }

    @Test
    void submitGuardShouldBeReentrantWithoutTransaction() {
        BpmTaskSubmitGuard guard = new BpmTaskSubmitGuard();
        assertDoesNotThrow(() -> {
            guard.acquire(701L);
            guard.acquire(701L);
        });
    }

    @Test
    @SuppressWarnings("unchecked")
    void postHandlerOverloadShouldDispatchWithActionType() {
        BpmNodeHandlerExecutor executor = new BpmNodeHandlerExecutor();
        FlowTaskTrigger mockTrigger = mock(FlowTaskTrigger.class);
        BpmEngine mockEngine = mock(BpmEngine.class);
        QueryService queryService = mock(QueryService.class);
        when(mockEngine.queryService()).thenReturn(queryService);
        NodeModel node = new NodeModel();
        node.setNodeKey("n1");
        node.setNodeName("审批节点");
        node.setType(1);
        Map<String, Object> handler = new HashMap<>();
        handler.put("actionCode", "system_log");
        handler.put("onAction", "jump");
        handler.put("order", 1);
        Map<String, Object> extend = new HashMap<>();
        extend.put("postHandlers", Collections.singletonList(handler));
        node.setExtendConfig(extend);
        ProcessModel model = new ProcessModel();
        model.setNodeConfig(node);
        BpmExtInstance ext = new BpmExtInstance();
        ext.setModelContent(BpmContext.toJson(model));
        when(queryService.getExtInstance(100L)).thenReturn(ext);
        ReflectionTestUtils.setField(executor, "flowTaskTrigger", mockTrigger);
        ReflectionTestUtils.setField(executor, "bpmEngine", mockEngine);

        executor.executePostHandlers(100L, "n1", 88L, "jump");

        verify(mockTrigger, times(1)).executeHookItem(eq(100L), eq(88L), eq("n1"), contains("后置处理器"),
                eq(handler), argThat((Map<String, Object> vars) -> "jump".equals(vars.get("actionType"))
                        && Long.valueOf(88L).equals(vars.get("taskId"))), eq(false));
    }
}
