package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.TaskEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.RuntimeService;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.notify.BpmNotifyMessage;
import com.shengyu.module.system.api.im.ImServiceAccountApi;
import com.shengyu.module.system.api.im.dto.ImBpmCardPushReqDTO;
import com.shengyu.module.system.api.im.dto.ImBpmCardStateUpdateReqDTO;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ImBpmNotifySenderTest {

    @Mock
    private ImServiceAccountApi imServiceAccountApi;
    @Mock
    private BpmExtInstanceMapper bpmExtInstanceMapper;
    @Mock
    private BpmEngine bpmEngine;
    @Mock
    private QueryService queryService;
    @Mock
    private RuntimeService runtimeService;

    @InjectMocks
    private ImBpmNotifySender sender;

    @Test
    void send_disablesQuickApprove_whenNodeHasRequiredSubForm() {
        BpmExtInstance ext = new BpmExtInstance();
        ext.setId(9001L);
        ext.setProcessName("采购审批");
        BpmHisInstance his = new BpmHisInstance();
        his.setId(9001L);
        his.setCreateId("100");
        his.setCreateBy("张三");
        his.setVariable("{\"title\":\"服务器采购申请\",\"urgent\":true,\"amount\":\"50000\"}");

        NodeModel node = new NodeModel();
        node.setNodeKey("approve_1");
        node.setExtendConfig(Map.of("subFormConfigs", "[{\"id\":\"s1\",\"requiredOnAgree\":true}]"));
        ProcessModel model = mock(ProcessModel.class);
        when(model.getNode("approve_1")).thenReturn(node);

        when(bpmExtInstanceMapper.selectById(9001L)).thenReturn(ext);
        when(bpmEngine.queryService()).thenReturn(queryService);
        when(bpmEngine.runtimeService()).thenReturn(runtimeService);
        when(queryService.getHistInstance(9001L)).thenReturn(his);
        when(runtimeService.getProcessModelByInstanceId(9001L)).thenReturn(model);

        BpmNotifyMessage msg = new BpmNotifyMessage()
                .setInstanceId(9001L)
                .setTaskId(8001L)
                .setTaskKey("approve_1")
                .setTaskName("财务审核")
                .setTenantId(1L)
                .setStartUserName("张三")
                .setAssigneeIds(List.of("200", "201"));

        sender.send(msg);

        ArgumentCaptor<ImBpmCardPushReqDTO> captor = ArgumentCaptor.forClass(ImBpmCardPushReqDTO.class);
        verify(imServiceAccountApi, timeout(2000)).pushBpmCard(captor.capture());

        ImBpmCardPushReqDTO pushed = captor.getValue();
        assertEquals("BPM_APPROVAL_CARD", pushed.getCardType());
        assertEquals("服务器采购申请", pushed.getTitle());
        assertTrue(Boolean.TRUE.equals(pushed.getUrgent()));
        assertTrue(Boolean.TRUE.equals(pushed.getHasRequiredSubForm()));
        assertFalse(Boolean.TRUE.equals(pushed.getAllowQuickApprove()));
        assertEquals(List.of(200L, 201L), pushed.getTargetUserIds());
    }

    @Test
    void onTaskLifecycleEvent_complete_updatesCardAndNotifiesApplicant() {
        BpmExtInstance ext = new BpmExtInstance();
        ext.setId(9001L);
        ext.setProcessName("请假审批");
        BpmHisInstance his = new BpmHisInstance();
        his.setId(9001L);
        his.setCreateId("100");
        his.setCreateBy("张三");
        his.setVariable("{\"title\":\"张三的年假申请\"}");

        when(bpmExtInstanceMapper.selectById(9001L)).thenReturn(ext);
        when(bpmEngine.queryService()).thenReturn(queryService);
        when(queryService.getHistInstance(9001L)).thenReturn(his);

        BpmTask task = new BpmTask();
        task.setId(8001L);
        task.setInstanceId(9001L);
        task.setTenantId(1L);
        task.setTaskName("直属主管审批");

        sender.onTaskLifecycleEvent(TaskEventType.complete, task, List.of(), BpmCreator.of("200", "李四"));

        ArgumentCaptor<ImBpmCardStateUpdateReqDTO> updateCaptor =
                ArgumentCaptor.forClass(ImBpmCardStateUpdateReqDTO.class);
        verify(imServiceAccountApi, timeout(2000)).updateBpmCardState(updateCaptor.capture());
        assertEquals("APPROVED", updateCaptor.getValue().getCardState());
        assertEquals("已同意", updateCaptor.getValue().getCardStateText());
        assertEquals(200L, updateCaptor.getValue().getActorUserId());

        ArgumentCaptor<ImBpmCardPushReqDTO> noticeCaptor =
                ArgumentCaptor.forClass(ImBpmCardPushReqDTO.class);
        verify(imServiceAccountApi, timeout(2000)).pushBpmCard(noticeCaptor.capture());
        assertEquals("BPM_NOTICE_CARD", noticeCaptor.getValue().getCardType());
        assertEquals(List.of(100L), noticeCaptor.getValue().getTargetUserIds());
    }

    @Test
    void onTaskLifecycleEvent_createCc_andRemoveActor_andUrge() {
        BpmExtInstance ext = new BpmExtInstance();
        ext.setId(9002L);
        ext.setProcessName("合同审批");
        BpmHisInstance his = new BpmHisInstance();
        his.setId(9002L);
        his.setCreateId("100");
        his.setCreateBy("王五");
        when(bpmExtInstanceMapper.selectById(9002L)).thenReturn(ext);
        when(bpmEngine.queryService()).thenReturn(queryService);
        when(queryService.getHistInstance(9002L)).thenReturn(his);

        BpmTask task = new BpmTask();
        task.setId(8002L);
        task.setInstanceId(9002L);
        task.setTenantId(1L);
        task.setTaskName("法务审批");

        BpmTaskActor ccActor = new BpmTaskActor();
        ccActor.setActorId("300");
        sender.onTaskLifecycleEvent(TaskEventType.createCc, task, List.of(ccActor), BpmCreator.of("200", "李四"));

        BpmTaskActor removedActor = new BpmTaskActor();
        removedActor.setActorId("301");
        sender.onTaskLifecycleEvent(TaskEventType.removeTaskActor, task, List.of(removedActor), BpmCreator.of("200", "李四"));

        sender.sendUrgeCard(9002L, List.of(302L), "王五");

        verify(imServiceAccountApi, timeout(2000).times(2)).pushBpmCard(any(ImBpmCardPushReqDTO.class));
        verify(imServiceAccountApi, timeout(2000)).pushWorkbenchBadge(List.of(301L));
    }

}
