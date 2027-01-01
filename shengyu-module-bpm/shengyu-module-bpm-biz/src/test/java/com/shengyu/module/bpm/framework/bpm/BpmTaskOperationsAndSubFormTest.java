package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.RuntimeService;
import com.shengyu.framework.bpm.core.TaskService;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisTaskActor;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.module.bpm.controller.admin.vo.dto.RejectTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAssigneeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCarbonCopyDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.service.impl.BpmProcessTaskServiceImpl;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.*;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class BpmTaskOperationsAndSubFormTest {

    @InjectMocks
    private BpmProcessTaskServiceImpl taskService;

    @Mock
    private BpmEngine bpmEngine;
    @Mock
    private QueryService queryService;
    @Mock
    private RuntimeService runtimeService;
    @Mock
    private TaskService engineTaskService;
    @Mock
    private BpmTaskActorMapper bpmTaskActorMapper;
    @Mock
    private BpmSystemUserHelper bpmSystemUserHelper;

    @BeforeEach
    void setUp() {
        lenient().when(bpmEngine.queryService()).thenReturn(queryService);
        lenient().when(bpmEngine.runtimeService()).thenReturn(runtimeService);
        lenient().when(bpmEngine.taskService()).thenReturn(engineTaskService);

        LoginUser user = new LoginUser();
        user.setId(100L);
        user.setNickname("测试审批人");
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(user, null));
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void testRejectExecutesEngineAndReturnsTrue() {
        BpmTask task = new BpmTask();
        task.setId(10L);
        task.setInstanceId(1000L);
        task.setTaskKey("approve_1");
        when(queryService.getTask(10L)).thenReturn(task);
        BpmTaskActor actor = new BpmTaskActor();
        actor.setActorId("100");
        actor.setActorType(0);
        when(bpmTaskActorMapper.selectListByTaskId(10L)).thenReturn(Collections.singletonList(actor));
        when(queryService.getActiveTaskActorsByTaskId(10L)).thenReturn(Optional.of(Collections.singletonList(actor)));
        lenient().when(engineTaskService.isAllowed(task, "100", false)).thenReturn(actor);
        when(bpmEngine.executeRejectTask(eq(task), eq("start"), any(BpmCreator.class), any(), eq(false)))
                .thenReturn(Optional.of(Collections.singletonList(task)));

        RejectTaskDTO dto = new RejectTaskDTO();
        dto.setTaskId(10L);
        dto.setNodeKey("start");
        dto.setReason("不符合规范");

        assertTrue(taskService.reject(dto, false));
        verify(bpmEngine).executeRejectTask(eq(task), eq("start"), any(BpmCreator.class), any(), eq(false));
    }

    @Test
    void testTransferRejectsCurrentActorAndAllowsNewAssignee() {
        BpmTask task = new BpmTask();
        task.setId(20L);
        when(queryService.getTask(20L)).thenReturn(task);

        BpmTaskActor currentActor = new BpmTaskActor();
        currentActor.setActorId("100");
        lenient().when(bpmTaskActorMapper.selectListByTaskId(20L)).thenReturn(Collections.singletonList(currentActor));
        lenient().when(queryService.getTaskActorsByTaskId(20L)).thenReturn(Collections.singletonList(currentActor));

        TaskTransferDTO overlapDto = new TaskTransferDTO();
        overlapDto.setTaskId(20L);
        TaskAssigneeDTO sameUser = new TaskAssigneeDTO();
        sameUser.setUserId("100");
        overlapDto.setAssigneeList(Collections.singletonList(sameUser));

        assertThrows(RuntimeException.class, () -> taskService.transfer(overlapDto, false));
        verify(engineTaskService, never()).transferTask(anyLong(), any(), any(), anyBoolean());
    }

    @Test
    void testCarbonCopyRejectsDuplicateCcActor() {
        BpmHisInstance hisInstance = new BpmHisInstance();
        hisInstance.setId(3000L);
        when(queryService.getHistInstance(3000L)).thenReturn(hisInstance);

        AdminUserRespDTO ccUser = new AdminUserRespDTO();
        ccUser.setId(201L);
        ccUser.setNickname("李四");
        when(bpmSystemUserHelper.getUserList(Collections.singletonList("201")))
                .thenReturn(Collections.singletonList(ccUser));

        BpmHisTaskActor existingCc = new BpmHisTaskActor();
        existingCc.setActorId("201");
        when(queryService.getCcTaskActorsByInstanceId(3000L))
                .thenReturn(Optional.of(Collections.singletonList(existingCc)));

        TaskCarbonCopyDTO dto = new TaskCarbonCopyDTO();
        dto.setInstanceId(3000L);
        dto.setUserIds(Collections.singletonList("201"));

        assertThrows(RuntimeException.class, () -> taskService.carbonCopy(dto, true));
    }

    @Test
    void testReclaimDelegatesToEngine() {
        when(engineTaskService.reclaimTask(eq(40L), any(BpmCreator.class), eq(false)))
                .thenReturn(Optional.of(Collections.singletonList(new BpmTask())));

        com.shengyu.module.bpm.controller.admin.vo.dto.TaskReclaimDTO dto =
                new com.shengyu.module.bpm.controller.admin.vo.dto.TaskReclaimDTO();
        dto.setInstanceId(4000L);
        dto.setTaskId(40L);
        assertTrue(taskService.reclaim(dto, BpmCreator.of("100", "测试审批人"), false));
    }

    @Test
    void testValidateNodeSubFormRequiredThrowsWhenMissingAndPassesWhenFilled() {
        BpmTask task = new BpmTask();
        task.setId(50L);
        task.setInstanceId(5000L);
        task.setTaskKey("node_subform");

        NodeModel nodeModel = new NodeModel();
        nodeModel.setNodeKey("node_subform");
        Map<String, Object> subFormCfg = new HashMap<>();
        subFormCfg.put("templateId", "99");
        subFormCfg.put("templateName", "出差明细");
        subFormCfg.put("requiredOnAgree", true);
        nodeModel.setExtendConfig(Collections.singletonMap("subFormConfigs", Collections.singletonList(subFormCfg)));

        ProcessModel processModel = mock(ProcessModel.class);
        when(processModel.getNode("node_subform")).thenReturn(nodeModel);
        when(runtimeService.getProcessModelByInstanceId(5000L)).thenReturn(processModel);

        assertThrows(RuntimeException.class, () ->
                ReflectionTestUtils.invokeMethod(taskService, "validateNodeSubFormRequired", task, ""));

        String filledSnapshot = "{\"subForms\":[{\"templateId\":\"99\",\"formData\":{\"days\":3}}]}";
        assertDoesNotThrow(() ->
                ReflectionTestUtils.invokeMethod(taskService, "validateNodeSubFormRequired", task, filledSnapshot));
    }

    @Test
    void testStartNodeRejectAndTransferBlocked() {
        BpmTask startTask = new BpmTask();
        startTask.setId(60L);
        startTask.setInstanceId(6000L);
        startTask.setTaskKey("root");
        startTask.setParentTaskId(0L);
        when(queryService.getTask(60L)).thenReturn(startTask);

        RejectTaskDTO rejectDto = new RejectTaskDTO();
        rejectDto.setTaskId(60L);
        rejectDto.setReason("尝试驳回发起人节点");
        assertThrows(RuntimeException.class, () -> taskService.reject(rejectDto, false));

        TaskTransferDTO transferDto = new TaskTransferDTO();
        transferDto.setTaskId(60L);
        assertThrows(RuntimeException.class, () -> taskService.transfer(transferDto, false));
    }
}
