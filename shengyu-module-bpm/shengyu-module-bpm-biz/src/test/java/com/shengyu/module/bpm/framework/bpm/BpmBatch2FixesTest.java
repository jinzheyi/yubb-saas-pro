package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.TaskService;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.framework.bpm.core.spring.adaptive.FlowJacksonHandler;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmAuditLogMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTransferConfigureMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;
import com.shengyu.module.bpm.job.BpmTimerTaskJob;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import com.shengyu.module.bpm.service.impl.BpmProcessMonitorServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmTransferConfigureServiceImpl;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * 第二批企业级修复的回归单测：
 * 1）触发器失败重试不会把审批任务当触发器任务自动推进；
 * 2）代理配置按流程范围（processScope）过滤；
 * 3）FlowTaskListener 代理对非指定成员节点同样生效且同一任务只转交一次；
 * 4）监控指标“触发器异常”口径按流程实例去重；
 * 5）超时升级/转办：多处理人跳过并留痕、兜底处理人生效并留痕、失败留痕。
 */
class BpmBatch2FixesTest {

    private FlowTaskTrigger flowTaskTrigger;
    private BpmTriggerLogMapper triggerLogMapper;
    private BpmTaskExtMapper taskExtMapper;
    private BpmEngine bpmEngine;
    private TaskService taskService;

    @BeforeAll
    static void initBpmJson() {
        BpmContext.setFlowJsonHandler(new FlowJacksonHandler());
        // 初始化 MyBatis-Plus 实体的 Lambda 缓存，便于脱离 Spring 容器验证 lambdaQuery 逻辑
        org.apache.ibatis.builder.MapperBuilderAssistant assistant = new org.apache.ibatis.builder.MapperBuilderAssistant(
                new com.baomidou.mybatisplus.core.MybatisConfiguration(), "");
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmHisInstance.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmTriggerLog.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmTask.class);
    }

    @BeforeEach
    void setUp() {
        flowTaskTrigger = new FlowTaskTrigger();
        triggerLogMapper = mock(BpmTriggerLogMapper.class);
        taskExtMapper = mock(BpmTaskExtMapper.class);
        bpmEngine = mock(BpmEngine.class);
        taskService = mock(TaskService.class);
        when(bpmEngine.taskService()).thenReturn(taskService);

        BpmTriggerActionHandler webhookHandler = new BpmTriggerActionHandler() {
            @Override
            public String getActionCode() {
                return "http_webhook";
            }

            @Override
            public String getActionName() {
                return "HTTP Webhook";
            }

            @Override
            public String getDescription() {
                return "mock";
            }

            @Override
            public void execute(com.shengyu.framework.bpm.core.model.NodeModel nodeModel,
                                com.shengyu.framework.bpm.core.core.Execution execution,
                                Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
            }

            @Override
            public Map<String, String> executeWithAudit(com.shengyu.framework.bpm.core.model.NodeModel nodeModel,
                                                        com.shengyu.framework.bpm.core.core.Execution execution,
                                                        Map<String, Object> triggerConfig,
                                                        Map<String, Object> resolvedParams) {
                Map<String, String> audit = new HashMap<>();
                audit.put("status", "200");
                audit.put("body", "{\"ok\":true}");
                return audit;
            }
        };
        ReflectionTestUtils.setField(flowTaskTrigger, "actionHandlers", Collections.singletonList(webhookHandler));
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmTriggerLogMapper", triggerLogMapper);
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmTaskExtMapper", taskExtMapper);
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmEngine", bpmEngine);
    }

    private BpmTriggerLog buildLog(Long taskId) {
        BpmTriggerLog log = new BpmTriggerLog();
        log.setId(10L);
        log.setInstanceId(100L);
        log.setTaskId(taskId);
        log.setNodeKey("n1");
        log.setNodeName("审批");
        log.setActionCode("http_webhook");
        log.setTriggerConfigJson("{\"url\":\"http://localhost/hook\"}");
        log.setResolvedParamsJson("{}");
        log.setRetryCount(0);
        log.setTenantId(1L);
        return log;
    }

    @Test
    void retryTriggerLogMustNotAdvanceApprovalTask() {
        BpmTriggerLog log = buildLog(66L);
        BpmTask approvalTask = new BpmTask();
        approvalTask.setId(66L);
        approvalTask.setPerformType(PerformType.sort.getValue());
        approvalTask.setTaskType(TaskType.approval.getValue());
        when(taskExtMapper.selectById(66L)).thenReturn(approvalTask);

        boolean ok = flowTaskTrigger.retryTriggerLog(log);

        assertTrue(ok, "动作重放应成功");
        assertEquals(1, log.getExecStatus(), "重试成功后日志应为成功状态");
        assertEquals(1, log.getRetryCount());
        verify(bpmEngine, never()).executeTask(anyLong(), any(BpmCreator.class), any(), anyBoolean());
    }

    @Test
    void retryTriggerLogShouldAdvanceTriggerTask() {
        BpmTriggerLog log = buildLog(77L);
        BpmTask triggerTask = new BpmTask();
        triggerTask.setId(77L);
        triggerTask.setPerformType(PerformType.trigger.getValue());
        triggerTask.setTaskType(TaskType.trigger.getValue());
        when(taskExtMapper.selectById(77L)).thenReturn(triggerTask);

        boolean ok = flowTaskTrigger.retryTriggerLog(log);

        assertTrue(ok);
        verify(bpmEngine, times(1)).executeTask(eq(77L), any(BpmCreator.class), any(), eq(false));
    }

    @Test
    void transferConfigureProcessScopeShouldFilterByProcessKey() {
        BpmTransferConfigureServiceImpl service = new BpmTransferConfigureServiceImpl();
        BpmTransferConfigureMapper configureMapper = mock(BpmTransferConfigureMapper.class);
        BpmProcessExtMapper processMapper = mock(BpmProcessExtMapper.class);
        BpmSystemUserHelper userHelper = mock(BpmSystemUserHelper.class);
        ReflectionTestUtils.setField(service, "baseMapper", configureMapper);
        ReflectionTestUtils.setField(service, "bpmProcessExtMapper", processMapper);
        ReflectionTestUtils.setField(service, "bpmSystemUserHelper", userHelper);

        BpmTransferConfigure configure = new BpmTransferConfigure();
        configure.setUserId("u1");
        configure.setTransferId("u2");
        configure.setProcessScope("leave,expense");
        configure.setEnable(1);
        when(configureMapper.selectBpmTransferConfigureByUserId(eq("u1"), any(Date.class), eq(1)))
                .thenReturn(configure);

        AdminUserRespDTO target = new AdminUserRespDTO();
        target.setId(2L);
        target.setNickname("代理人B");
        when(userHelper.getUser("u2")).thenReturn(target);

        BpmProcess leaveProcess = new BpmProcess();
        leaveProcess.setId(11L);
        leaveProcess.setProcessKey("leave");
        when(processMapper.selectById(11L)).thenReturn(leaveProcess);

        BpmProcess otherProcess = new BpmProcess();
        otherProcess.setId(12L);
        otherProcess.setProcessKey("purchase");
        when(processMapper.selectById(12L)).thenReturn(otherProcess);

        // 流程在范围内 -> 生效
        TaskTransferVO hit = service.getTaskTransfer("u1", 11L);
        assertNotNull(hit);
        assertEquals("2", hit.getId());
        assertEquals("代理人B", hit.getUsername());

        // 流程不在范围内 -> 不生效
        assertNull(service.getTaskTransfer("u1", 12L), "不在生效流程范围内的流程不应被代理");

        // 配置了范围但未传 processId -> 不生效（避免越权代理）
        assertNull(service.getTaskTransfer("u1", null));

        // 兼容 JSON 数组格式的范围配置
        configure.setProcessScope("[\"leave\",\"expense\"]");
        assertNotNull(service.getTaskTransfer("u1", 11L));
    }

    @Test
    void flowTaskListenerShouldTransferOnceForAnyUserActorNode() {
        FlowTaskListener listener = new FlowTaskListener();
        BpmEngine engine = mock(BpmEngine.class);
        QueryService queryService = mock(QueryService.class);
        TaskService ts = mock(TaskService.class);
        when(engine.queryService()).thenReturn(queryService);
        when(engine.taskService()).thenReturn(ts);
        when(queryService.getHistInstance(300L)).thenReturn(new BpmHisInstance());

        BpmExtInstance extInstance = new BpmExtInstance();
        extInstance.setProcessId(88L);
        BpmExtInstanceMapper extMapper = mock(BpmExtInstanceMapper.class);
        when(extMapper.selectById(300L)).thenReturn(extInstance);

        IBpmTransferConfigureService transferService = mock(IBpmTransferConfigureService.class);
        TaskTransferVO transfer = new TaskTransferVO();
        transfer.setId("900");
        transfer.setUsername("代理人");
        when(transferService.getTaskTransfer("u1", 88L)).thenReturn(transfer);

        ReflectionTestUtils.setField(listener, "bpmEngine", engine);
        ReflectionTestUtils.setField(listener, "bpmExtInstanceMapper", extMapper);
        ReflectionTestUtils.setField(listener, "bpmTransferConfigureService", transferService);

        BpmTask task = new BpmTask();
        task.setId(501L);
        task.setInstanceId(300L);
        task.setTenantId(1L);
        task.setTaskType(TaskType.approval.getValue());
        task.setPerformType(PerformType.countersign.getValue());

        BpmTaskActor a1 = new BpmTaskActor();
        a1.setActorId("u1");
        a1.setActorType(ActorType.user.getValue());
        BpmTaskActor a2 = new BpmTaskActor();
        a2.setActorId("u2");
        a2.setActorType(ActorType.user.getValue());

        ReflectionTestUtils.invokeMethod(listener, "handleCreateEvent", task, Arrays.asList(a1, a2), null,
                BpmCreator.of(1L, "1", "发起人"), false);

        verify(transferService, atLeastOnce()).getTaskTransfer(eq("u1"), eq(88L));
        verify(engine.taskService(), times(1)).transferTask(eq(501L), argThat(c -> "u1".equals(c.getCreateId())), any(BpmCreator.class), eq(true));
        verify(transferService, never()).getTaskTransfer(eq("u2"), any());
    }

    @Test
    void monitorMetricsShouldCountDistinctTriggerErrorInstances() {
        BpmProcessMonitorServiceImpl service = new BpmProcessMonitorServiceImpl();
        BpmHisInstanceExtMapper hisMapper = mock(BpmHisInstanceExtMapper.class);
        BpmTriggerLogMapper logMapper = mock(BpmTriggerLogMapper.class);
        BpmAuditLogMapper auditMapper = mock(BpmAuditLogMapper.class);
        BpmHisTaskExtMapper hisTaskMapper = mock(BpmHisTaskExtMapper.class);
        ReflectionTestUtils.setField(service, "bpmHisInstanceExtMapper", hisMapper);
        ReflectionTestUtils.setField(service, "bpmTriggerLogMapper", logMapper);
        ReflectionTestUtils.setField(service, "bpmAuditLogMapper", auditMapper);
        ReflectionTestUtils.setField(service, "bpmHisTaskExtMapper", hisTaskMapper);

        when(hisMapper.selectCount(any())).thenReturn(3L);
        when(hisMapper.selectList(any())).thenReturn(Collections.emptyList());
        when(logMapper.selectObjs(any())).thenReturn(Arrays.asList("1001", "1002", "1003"));
        when(logMapper.selectCount(any())).thenReturn(0L);
        when(hisTaskMapper.selectCount(any())).thenReturn(0L);

        MonitorMetricsVO metrics = service.getMonitorMetrics();
        assertEquals(3L, metrics.getTriggerErrorCount(), "指标应为去重后的异常流程实例数");
        assertEquals(3L, metrics.getRunningCount());
        verify(logMapper, times(1)).selectObjs(any());
    }

    @Test
    void timeoutEscalationShouldSkipMultiActorAndAudit() {
        BpmTimerTaskJob job = new BpmTimerTaskJob();
        BpmTaskExtMapper taskMapper = mock(BpmTaskExtMapper.class);
        BpmTaskActorMapper actorMapper = mock(BpmTaskActorMapper.class);
        IBpmProcessMonitorService monitorService = mock(IBpmProcessMonitorService.class);
        IBpmProcessTaskService processTaskService = mock(IBpmProcessTaskService.class);
        ReflectionTestUtils.setField(job, "bpmTaskExtMapper", taskMapper);
        ReflectionTestUtils.setField(job, "bpmTaskActorMapper", actorMapper);
        ReflectionTestUtils.setField(job, "processMonitorService", monitorService);
        ReflectionTestUtils.setField(job, "processTaskService", processTaskService);
        ReflectionTestUtils.setField(job, "bpmEngine", mock(BpmEngine.class));

        BpmTask task = new BpmTask();
        task.setId(601L);
        task.setInstanceId(700L);
        task.setTenantId(1L);

        BpmTaskActor a1 = new BpmTaskActor();
        a1.setActorId("u1");
        a1.setActorType(ActorType.user.getValue());
        BpmTaskActor a2 = new BpmTaskActor();
        a2.setActorId("u2");
        a2.setActorType(ActorType.user.getValue());
        when(actorMapper.selectListByTaskIds(Collections.singletonList(601L))).thenReturn(Arrays.asList(a1, a2));

        ReflectionTestUtils.invokeMethod(job, "escalateOrTransferTimeoutTask", task,
                new com.shengyu.framework.bpm.core.model.NodeModel(), true, new Date());

        verify(monitorService, times(1)).recordAuditLog(eq(700L), eq(601L), eq("TIMEOUT_NO_TARGET"),
                contains("多个处理人"), isNull(), isNull());
        verify(taskMapper, times(1)).updateById(any(BpmTask.class));
        verify(processTaskService, never()).transfer(any(TaskTransferDTO.class), anyBoolean());
    }

    @Test
    void timeoutTransferShouldUseFallbackUserAndAuditSuccess() {
        BpmTimerTaskJob job = new BpmTimerTaskJob();
        BpmTaskExtMapper taskMapper = mock(BpmTaskExtMapper.class);
        BpmTaskActorMapper actorMapper = mock(BpmTaskActorMapper.class);
        BpmExtInstanceMapper extMapper = mock(BpmExtInstanceMapper.class);
        BpmSystemUserHelper userHelper = mock(BpmSystemUserHelper.class);
        IBpmTransferConfigureService transferService = mock(IBpmTransferConfigureService.class);
        IBpmProcessTaskService processTaskService = mock(IBpmProcessTaskService.class);
        IBpmProcessMonitorService monitorService = mock(IBpmProcessMonitorService.class);
        ReflectionTestUtils.setField(job, "bpmTaskExtMapper", taskMapper);
        ReflectionTestUtils.setField(job, "bpmTaskActorMapper", actorMapper);
        ReflectionTestUtils.setField(job, "bpmExtInstanceMapper", extMapper);
        ReflectionTestUtils.setField(job, "bpmSystemUserHelper", userHelper);
        ReflectionTestUtils.setField(job, "bpmTransferConfigureService", transferService);
        ReflectionTestUtils.setField(job, "processTaskService", processTaskService);
        ReflectionTestUtils.setField(job, "processMonitorService", monitorService);
        ReflectionTestUtils.setField(job, "bpmEngine", mock(BpmEngine.class));

        BpmTask task = new BpmTask();
        task.setId(602L);
        task.setInstanceId(701L);
        task.setTenantId(1L);
        BpmTaskActor actor = new BpmTaskActor();
        actor.setActorId("u1");
        actor.setActorType(ActorType.user.getValue());
        when(actorMapper.selectListByTaskIds(Collections.singletonList(602L)))
                .thenReturn(Collections.singletonList(actor));

        BpmExtInstance ext = new BpmExtInstance();
        ext.setProcessId(99L);
        when(extMapper.selectById(701L)).thenReturn(ext);
        when(transferService.getTaskTransfer("u1", 99L)).thenReturn(null);

        com.shengyu.framework.bpm.core.model.NodeModel nodeModel =
                new com.shengyu.framework.bpm.core.model.NodeModel();
        Map<String, Object> extendConfig = new HashMap<>();
        extendConfig.put("timeoutFallbackUserId", "12");
        nodeModel.setExtendConfig(extendConfig);

        AdminUserRespDTO fallbackUser = new AdminUserRespDTO();
        fallbackUser.setId(12L);
        fallbackUser.setNickname("兜底处理人");
        when(userHelper.getUser("12")).thenReturn(fallbackUser);
        when(processTaskService.transfer(any(TaskTransferDTO.class), eq(true))).thenReturn(true);

        ReflectionTestUtils.invokeMethod(job, "escalateOrTransferTimeoutTask", task, nodeModel, false, new Date());

        verify(processTaskService, times(1)).transfer(any(TaskTransferDTO.class), eq(true));
        verify(monitorService, times(1)).recordAuditLog(eq(701L), eq(602L), eq("TIMEOUT_TRANSFER"),
                contains("12"), isNull(), isNull());
        verify(taskMapper, times(1)).updateById(any(BpmTask.class));
    }
}
