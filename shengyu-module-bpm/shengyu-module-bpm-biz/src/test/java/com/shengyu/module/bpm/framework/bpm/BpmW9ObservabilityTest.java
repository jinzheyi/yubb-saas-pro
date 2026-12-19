package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisTask;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorTrendVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.NodeDurationVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TraceChainVO;
import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmAuditLogMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.BpmMonitorAlertProperties;
import com.shengyu.module.bpm.job.BpmMonitorAlertJob;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.module.bpm.service.impl.BpmProcessMonitorServiceImpl;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * W9 可观测性回归单测：
 * 1. 监控指标扩展（在途逾期/超时结束/触发器成功率/自动通过率/平均耗时单位修正）；
 * 2. 审计日志自动填充 hookType 与 traceId；
 * 3. 节点耗时聚合排序；
 * 4. 7 日趋势补齐空日期；
 * 5. 按 traceId 串联审计与触发器日志；
 * 6. 监控告警任务阈值判断与通知发送。
 */
class BpmW9ObservabilityTest {

    private BpmProcessMonitorServiceImpl service;
    private BpmHisInstanceExtMapper hisInstanceMapper;
    private BpmTriggerLogMapper triggerLogMapper;
    private BpmHisTaskExtMapper hisTaskMapper;
    private BpmAuditLogMapper auditLogMapper;

    @org.junit.jupiter.api.BeforeAll
    static void initTableInfo() {
        org.apache.ibatis.builder.MapperBuilderAssistant assistant =
            new org.apache.ibatis.builder.MapperBuilderAssistant(
                new com.baomidou.mybatisplus.core.MybatisConfiguration(), "");
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmHisTask.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmHisInstance.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmAuditLog.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmTriggerLog.class);
    }

    @BeforeEach
    void setUp() {
        service = new BpmProcessMonitorServiceImpl();
        hisInstanceMapper = mock(BpmHisInstanceExtMapper.class);
        triggerLogMapper = mock(BpmTriggerLogMapper.class);
        hisTaskMapper = mock(BpmHisTaskExtMapper.class);
        auditLogMapper = mock(BpmAuditLogMapper.class);
        ReflectionTestUtils.setField(service, "bpmHisInstanceExtMapper", hisInstanceMapper);
        ReflectionTestUtils.setField(service, "bpmTriggerLogMapper", triggerLogMapper);
        ReflectionTestUtils.setField(service, "bpmHisTaskExtMapper", hisTaskMapper);
        ReflectionTestUtils.setField(service, "bpmAuditLogMapper", auditLogMapper);
    }

    @Test
    void metricsAggregateRatesAndDuration() {
        // running, timeoutClosed, runningOverdue, completed
        when(hisInstanceMapper.selectCount(any())).thenReturn(10L, 2L, 3L, 20L);
        BpmHisInstance d1 = new BpmHisInstance();
        d1.setDuration(600_000L); // 10 分钟
        BpmHisInstance d2 = new BpmHisInstance();
        d2.setDuration(1_800_000L); // 30 分钟
        when(hisInstanceMapper.selectList(any())).thenReturn(Arrays.asList(d1, d2));
        when(triggerLogMapper.selectObjs(any())).thenReturn(new ArrayList<Object>(Arrays.asList(1L, 2L)));
        // success, retry, deadLetter
        when(triggerLogMapper.selectCount(any())).thenReturn(8L, 1L, 1L);
        // autoPass, handled
        when(hisTaskMapper.selectCount(any())).thenReturn(4L, 10L);

        MonitorMetricsVO vo = service.getMonitorMetrics();
        assertEquals(Long.valueOf(10L), vo.getRunningCount());
        assertEquals(Long.valueOf(3L), vo.getRunningOverdueCount());
        assertEquals(Long.valueOf(2L), vo.getTimeoutClosedCount());
        assertEquals(Long.valueOf(5L), vo.getTimeoutCount());
        assertEquals(Long.valueOf(20L), vo.getCompletedCount());
        assertEquals(Long.valueOf(2L), vo.getTriggerErrorCount());
        assertEquals(Long.valueOf(8L), vo.getTriggerSuccessCount());
        assertEquals(Long.valueOf(10L), vo.getTriggerTotalCount());
        assertEquals(80.0, vo.getTriggerSuccessRate(), 0.001);
        assertEquals(Long.valueOf(1L), vo.getTriggerDeadLetterCount());
        assertEquals(20.0, vo.getAvgDurationMinutes(), 0.001);
        assertEquals(Long.valueOf(4L), vo.getAutoPassCount());
        assertEquals(40.0, vo.getAutoPassRate(), 0.001);
        assertNotNull(vo.getGeneratedAt());
    }

    @Test
    void auditLogFillsTraceIdAndHookType() {
        service.recordAuditLog(100L, 200L, "TIMEOUT_ESCALATE", "超时升级", null, null);
        service.recordAuditLog(100L, null, "MONITOR_EDIT_FORM", "运维改表单", null, null);
        ArgumentCaptor<BpmAuditLog> captor = ArgumentCaptor.forClass(BpmAuditLog.class);
        verify(auditLogMapper, times(2)).insert(captor.capture());
        List<BpmAuditLog> logs = captor.getAllValues();
        assertEquals("TIMEOUT_AUTO", logs.get(0).getHookType());
        assertNotNull(logs.get(0).getTraceId());
        assertFalse(logs.get(0).getTraceId().trim().isEmpty());
        assertEquals("OPERATION", logs.get(1).getHookType());
        assertNotNull(logs.get(1).getTraceId());

        assertEquals("HOOK", BpmProcessMonitorServiceImpl.resolveHookType("HOOK_ON_START"));
        assertEquals("ALERT", BpmProcessMonitorServiceImpl.resolveHookType("MONITOR_ALERT"));
    }

    @Test
    void nodeDurationAggregatesByNodeKey() {
        BpmHisTask t1 = new BpmHisTask();
        t1.setTaskKey("n1");
        t1.setTaskName("部门审批");
        t1.setDuration(600_000L);
        BpmHisTask t2 = new BpmHisTask();
        t2.setTaskKey("n1");
        t2.setTaskName("部门审批");
        t2.setDuration(1_800_000L);
        BpmHisTask t3 = new BpmHisTask();
        t3.setTaskKey("n2");
        t3.setTaskName("财务审批");
        t3.setDuration(300_000L);
        when(hisTaskMapper.selectList(any())).thenReturn(Arrays.asList(t1, t2, t3));

        List<NodeDurationVO> list = service.listNodeDuration(30);
        assertEquals(2, list.size());
        assertEquals("n1", list.get(0).getNodeKey());
        assertEquals("部门审批", list.get(0).getNodeName());
        assertEquals(Long.valueOf(2L), list.get(0).getTaskCount());
        assertEquals(20.0, list.get(0).getAvgDurationMinutes(), 0.001);
        assertEquals(30.0, list.get(0).getMaxDurationMinutes(), 0.001);
        assertEquals(10.0, list.get(0).getMinDurationMinutes(), 0.001);
        assertEquals("n2", list.get(1).getNodeKey());
        assertEquals(5.0, list.get(1).getAvgDurationMinutes(), 0.001);
    }

    @Test
    void trendFillsDaysAndCountsStates() {
        Date now = new Date();
        java.time.LocalDateTime nowTime = java.time.LocalDateTime.now();
        BpmHisInstance started = new BpmHisInstance();
        started.setCreateTime(nowTime);
        started.setEndTime(now);
        started.setInstanceState(1);
        BpmHisInstance rejected = new BpmHisInstance();
        rejected.setCreateTime(nowTime);
        rejected.setEndTime(now);
        rejected.setInstanceState(2);
        BpmHisInstance running = new BpmHisInstance();
        running.setCreateTime(nowTime);
        running.setInstanceState(0);
        when(hisInstanceMapper.selectList(any())).thenReturn(Arrays.asList(started, rejected, running));

        List<MonitorTrendVO> trend = service.listTrend(7);
        assertEquals(7, trend.size());
        MonitorTrendVO today = trend.get(6);
        assertEquals(Long.valueOf(3L), today.getStartedCount());
        assertEquals(Long.valueOf(1L), today.getCompletedCount());
        assertEquals(Long.valueOf(1L), today.getRejectedCount());
        assertEquals(Long.valueOf(0L), today.getTimeoutCount());
        assertEquals(Long.valueOf(0L), trend.get(0).getStartedCount());
    }

    @Test
    void traceChainCollectsInstanceAndTaskIds() {
        BpmAuditLog audit = new BpmAuditLog();
        audit.setInstanceId(100L);
        audit.setTaskId(200L);
        audit.setTraceId("trace-1");
        BpmTriggerLog trigger = new BpmTriggerLog();
        trigger.setInstanceId(100L);
        trigger.setTaskId(300L);
        trigger.setTraceId("trace-1");
        when(auditLogMapper.selectList(any())).thenReturn(Collections.singletonList(audit));
        when(triggerLogMapper.selectList(any())).thenReturn(Collections.singletonList(trigger));

        TraceChainVO chain = service.getTraceChain("trace-1");
        assertEquals("trace-1", chain.getTraceId());
        assertEquals(1, chain.getAuditLogs().size());
        assertEquals(1, chain.getTriggerLogs().size());
        assertEquals(Collections.singletonList(100L), chain.getInstanceIds());
        assertTrue(chain.getTaskIds().containsAll(Arrays.asList(200L, 300L)));
    }

    @Test
    void alertJobEvaluatesThresholdsAndSendsNotify() {
        BpmMonitorAlertProperties props = new BpmMonitorAlertProperties();
        props.setEnabled(true);
        props.setReceiverUserIds(Collections.singletonList(1L));
        props.setOverdueThreshold(1);
        props.setTriggerErrorThreshold(5);
        props.setDeadLetterThreshold(1);
        props.setTemplateCode("bpm-monitor-alert");

        MonitorMetricsVO metrics = new MonitorMetricsVO();
        metrics.setRunningOverdueCount(2L);
        metrics.setTriggerErrorCount(6L);
        metrics.setTriggerDeadLetterCount(1L);
        IBpmProcessMonitorService monitorService = mock(IBpmProcessMonitorService.class);
        when(monitorService.getMonitorMetrics()).thenReturn(metrics);
        NotifyMessageSendApi notifyApi = mock(NotifyMessageSendApi.class);

        BpmMonitorAlertJob job = new BpmMonitorAlertJob();
        ReflectionTestUtils.setField(job, "alertProperties", props);
        ReflectionTestUtils.setField(job, "processMonitorService", monitorService);
        ReflectionTestUtils.setField(job, "notifyMessageSendApi", notifyApi);

        List<String> alerts = job.evaluateAlerts();
        assertEquals(3, alerts.size());
        assertTrue(alerts.get(0).contains("在途逾期实例 2 个"));
        assertTrue(alerts.get(1).contains("触发器异常实例 6 个"));
        assertTrue(alerts.get(2).contains("死信"));

        job.sendAlerts(alerts);
        ArgumentCaptor<NotifySendSingleToUserReqDTO> captor = ArgumentCaptor.forClass(NotifySendSingleToUserReqDTO.class);
        verify(notifyApi, times(1)).sendSingleMessageToAdmin(captor.capture());
        assertEquals(Long.valueOf(1L), captor.getValue().getUserId());
        assertEquals("bpm-monitor-alert", captor.getValue().getTemplateCode());
        assertTrue(String.valueOf(captor.getValue().getTemplateParams().get("alertContent")).contains("在途逾期实例"));
        verify(monitorService, times(1)).recordAuditLog(any(), any(), any(), any(), any(), any());
    }
}
