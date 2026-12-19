package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.InstanceEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.spring.adaptive.FlowJacksonHandler;
import com.shengyu.framework.bpm.core.spring.event.FlowEvent;
import com.shengyu.framework.bpm.core.spring.event.InstanceEvent;
import com.shengyu.framework.common.exception.ServiceException;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.HashMap;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * 生命周期钩子语义回归单测：
 * 1）forceComplete / remove 事件映射到 onTerminate（含 FlowEvent 内嵌 InstanceEvent 场景）；
 * 2）syncMode=block 时钩子失败向上抛出并中断后续钩子；
 * 3）onStart 在表单落库后同步执行一次，异步 start 事件不重复执行。
 */
class BpmLifecycleHookDispatcherTest {

    private static final String SETTING_ON_TERMINATE_BLOCK = "{\"lifecycleHooks\":{\"onTerminate\":[{\"actionCode\":\"system_log\",\"syncMode\":\"block\"}]}}";
    private static final String SETTING_ON_START = "{\"lifecycleHooks\":{\"onStart\":[{\"actionCode\":\"system_log\",\"syncMode\":\"async\"}]}}";

    @BeforeAll
    static void initJson() {
        BpmContext.setFlowJsonHandler(new FlowJacksonHandler());
    }

    private BpmLifecycleHookDispatcher newDispatcher(BpmEngine engine, FlowTaskTrigger trigger) {
        BpmLifecycleHookDispatcher dispatcher = new BpmLifecycleHookDispatcher();
        ReflectionTestUtils.setField(dispatcher, "bpmEngine", engine);
        ReflectionTestUtils.setField(dispatcher, "flowTaskTrigger", trigger);
        return dispatcher;
    }

    private BpmExtInstance ext(Long instanceId, String setting) {
        BpmExtInstance ext = new BpmExtInstance();
        ext.setId(instanceId);
        ext.setProcessSetting(setting);
        return ext;
    }

    private BpmHisInstance his(Long instanceId) {
        BpmHisInstance his = new BpmHisInstance();
        his.setId(instanceId);
        his.setTenantId(1L);
        his.setProcessId(10L);
        his.setCreateId("1");
        return his;
    }

    @Test
    void forceCompleteAndRemoveShouldMapToOnTerminate() {
        BpmEngine engine = mock(BpmEngine.class);
        QueryService queryService = mock(QueryService.class);
        when(engine.queryService()).thenReturn(queryService);
        when(queryService.getExtInstance(1L)).thenReturn(ext(1L, SETTING_ON_TERMINATE_BLOCK));
        FlowTaskTrigger trigger = mock(FlowTaskTrigger.class);
        BpmLifecycleHookDispatcher dispatcher = newDispatcher(engine, trigger);

        // forceComplete -> onTerminate
        InstanceEvent forceEvent = new InstanceEvent();
        forceEvent.setEventType(InstanceEventType.forceComplete);
        forceEvent.setBpmInstance(his(1L));
        dispatcher.onInstanceEvent(forceEvent);
        verify(trigger, times(1)).executeHookItem(eq(1L), isNull(), eq("lifecycle_onTerminate"), anyString(),
                anyMap(), anyMap(), eq(true));

        // remove 通过 FlowEvent 内嵌 InstanceEvent 发布
        reset(trigger);
        FlowEvent flowEvent = new FlowEvent();
        InstanceEvent removeEvent = new InstanceEvent();
        removeEvent.setEventType(InstanceEventType.remove);
        removeEvent.setBpmInstance(his(1L));
        flowEvent.setInstanceEvent(removeEvent);
        dispatcher.onFlowEvent(flowEvent);
        verify(trigger, times(1)).executeHookItem(eq(1L), isNull(), eq("lifecycle_onTerminate"), anyString(),
                anyMap(), anyMap(), eq(true));
    }

    @Test
    void blockSyncModeShouldPropagateFailure() {
        BpmEngine engine = mock(BpmEngine.class);
        QueryService queryService = mock(QueryService.class);
        when(engine.queryService()).thenReturn(queryService);
        when(queryService.getExtInstance(2L)).thenReturn(ext(2L, SETTING_ON_TERMINATE_BLOCK));
        FlowTaskTrigger trigger = mock(FlowTaskTrigger.class);
        when(trigger.executeHookItem(eq(2L), isNull(), anyString(), anyString(), anyMap(), anyMap(), eq(true)))
                .thenThrow(new ServiceException(400, "阻断"));
        BpmLifecycleHookDispatcher dispatcher = newDispatcher(engine, trigger);

        InstanceEvent event = new InstanceEvent();
        event.setEventType(InstanceEventType.forceComplete);
        event.setBpmInstance(his(2L));
        ServiceException ex = assertThrows(ServiceException.class, () -> dispatcher.onInstanceEvent(event));
        assertEquals("阻断", ex.getMessage());
    }

    @Test
    void onStartShouldRunOnceSynchronouslyAndSkipAsyncDuplicate() {
        BpmEngine engine = mock(BpmEngine.class);
        QueryService queryService = mock(QueryService.class);
        when(engine.queryService()).thenReturn(queryService);
        when(queryService.getExtInstance(3L)).thenReturn(ext(3L, SETTING_ON_START));
        when(queryService.getHistInstance(3L)).thenReturn(his(3L));
        FlowTaskTrigger trigger = mock(FlowTaskTrigger.class);
        BpmLifecycleHookDispatcher dispatcher = newDispatcher(engine, trigger);

        // 表单落库后的同步触发
        dispatcher.executeOnStart(3L);
        verify(trigger, times(1)).executeHookItem(eq(3L), isNull(), eq("lifecycle_onStart"), anyString(),
                anyMap(), anyMap(), eq(false));

        // 随后的异步 start 事件应被去重跳过
        InstanceEvent startEvent = new InstanceEvent();
        startEvent.setEventType(InstanceEventType.start);
        startEvent.setBpmInstance(his(3L));
        dispatcher.onInstanceEvent(startEvent);
        verify(trigger, times(1)).executeHookItem(eq(3L), isNull(), eq("lifecycle_onStart"), anyString(),
                anyMap(), anyMap(), anyBoolean());

        // 未经过同步触发的实例（如草稿提交等路径），异步 start 事件仍会执行
        when(queryService.getExtInstance(4L)).thenReturn(ext(4L, SETTING_ON_START));
        InstanceEvent otherStart = new InstanceEvent();
        otherStart.setEventType(InstanceEventType.start);
        otherStart.setBpmInstance(his(4L));
        dispatcher.onInstanceEvent(otherStart);
        verify(trigger, times(1)).executeHookItem(eq(4L), isNull(), eq("lifecycle_onStart"), anyString(),
                anyMap(), anyMap(), eq(false));
    }
}
