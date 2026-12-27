package com.shengyu.module.system.service.im;

import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.websocket.core.protocol.MenuBadge;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.module.system.api.im.ImServiceAccountApi;
import com.shengyu.module.system.api.im.dto.ImBpmCardPushReqDTO;
import com.shengyu.module.system.api.im.dto.ImBpmCardStateUpdateReqDTO;
import com.shengyu.module.system.api.workbench.WorkbenchBpmSummarySpi;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import com.shengyu.module.system.dal.dataobject.im.ImChatDO;
import com.shengyu.module.system.dal.dataobject.im.ImChatMessageDO;
import com.shengyu.module.system.dal.dataobject.im.ImChatUserDO;
import com.shengyu.module.system.dal.mysql.im.ImChatMapper;
import com.shengyu.module.system.dal.mysql.im.ImChatMessageMapper;
import com.shengyu.module.system.dal.mysql.im.ImChatUserMapper;
import com.shengyu.module.system.dal.mysql.im.ImConversationUserStateMapper;
import com.shengyu.module.system.enums.im.ImConversationTypeEnum;
import com.shengyu.module.system.enums.im.ImMessageTypeEnum;
import com.shengyu.module.system.service.im.push.ImPushDispatcher;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ImServiceAccountServiceImplTest {

    @Mock
    private ImChatMapper imChatMapper;
    @Mock
    private ImChatUserMapper imChatUserMapper;
    @Mock
    private ImChatMessageMapper imChatMessageMapper;
    @Mock
    private ImConversationUserStateMapper conversationUserStateMapper;
    @Mock
    private ImCursorVersionService cursorVersionService;
    @Mock
    private NettyMessageSender messageSender;
    @Mock
    private ImBadgeService imBadgeService;
    @Mock
    private ImPushDispatcher imPushDispatcher;
    @Mock
    private ImGroupService imGroupService;
    @Mock
    private WorkbenchBpmSummarySpi workbenchBpmSummarySpi;

    @InjectMocks
    private ImServiceAccountServiceImpl serviceAccountService;

    @BeforeEach
    void setUp() {
        TenantContextHolder.setTenantId(1L);
    }

    @AfterEach
    void tearDown() {
        TenantContextHolder.clear();
    }

    @Test
    void pushBpmCard_createsOaAssistantChat_persistsCustomMessage_andPushesWsBadgeFcm() {
        ImChatDO oaChat = ImChatDO.builder()
                .id(5001L)
                .chatType(ImConversationTypeEnum.SERVICE_ACCOUNT.getType())
                .serviceCode(ImServiceAccountApi.SERVICE_CODE_OA_ASSISTANT)
                .singleUser1(200L)
                .singleUser2(ImServiceAccountApi.OA_ASSISTANT_VIRTUAL_ID)
                .build();
        when(imChatMapper.selectServiceAccountChat(200L, ImServiceAccountApi.SERVICE_CODE_OA_ASSISTANT))
                .thenReturn(null, oaChat);
        when(imChatMapper.nextSequence(5001L)).thenReturn(1L);
        when(cursorVersionService.allocateNextCursorVersion(1L, 200L)).thenReturn(10L);
        when(imChatUserMapper.selectAnyByUserIdAndChatId(200L, 5001L)).thenReturn(null);

        ImBpmCardPushReqDTO req = ImBpmCardPushReqDTO.builder()
                .targetUserIds(List.of(200L))
                .cardType("BPM_APPROVAL_CARD")
                .instanceId(9001L)
                .taskId(8001L)
                .processName("差旅报销")
                .title("张三的差旅报销")
                .applicantName("张三")
                .nodeName("部门经理审批")
                .urgent(true)
                .fields(List.of(Map.of("label", "金额", "value", "3500元")))
                .cardState("PENDING")
                .cardStateText("待审批")
                .allowQuickApprove(true)
                .build();

        serviceAccountService.pushBpmCard(req);

        // 1. 验证创建服务号会话 + 默认置顶
        verify(imChatMapper).insertServiceAccountChatIfAbsent(eq(1L), anyLong(), eq(200L),
                eq(ImServiceAccountApi.SERVICE_CODE_OA_ASSISTANT), eq(1));
        ArgumentCaptor<ImChatUserDO> chatUserCaptor = ArgumentCaptor.forClass(ImChatUserDO.class);
        verify(imChatUserMapper).insertIgnore(chatUserCaptor.capture());
        assertTrue(Boolean.TRUE.equals(chatUserCaptor.getValue().getIsPinned()));
        assertEquals(ImMessageTypeEnum.CUSTOM.getType(), chatUserCaptor.getValue().getLastMessageType());

        // 2. 验证落库 CUSTOM(9) 消息 rev=1
        ArgumentCaptor<ImChatMessageDO> msgCaptor = ArgumentCaptor.forClass(ImChatMessageDO.class);
        verify(imChatMessageMapper).insert(msgCaptor.capture());
        assertEquals(ImMessageTypeEnum.CUSTOM.getType(), msgCaptor.getValue().getMessageType());
        assertEquals(1L, msgCaptor.getValue().getRev());
        JSONObject saved = JSONUtil.parseObj(msgCaptor.getValue().getContent());
        assertEquals("BPM_APPROVAL_CARD", saved.getStr("type"));
        assertEquals("9001", saved.getStr("instanceId"));
        assertEquals("8001", saved.getStr("taskId"));
        assertTrue(saved.getBool("allowQuickApprove"));

        // 3. 验证实时 WS + 角标 + FCM
        verify(messageSender).sendToUserWithFullInfo(
                eq(200L), eq(MessageType.CUSTOM), any(TextMessage.class),
                eq(ImServiceAccountApi.OA_ASSISTANT_VIRTUAL_ID), eq("办公助手"), eq(""),
                eq(200L), eq(0L), eq(1L), anyLong(), eq(1L), eq(5001L), eq(10L), eq(1L), anyString());
        verify(imBadgeService).pushBadgeUpdate(200L);
        verify(imPushDispatcher).dispatchMessage(eq(1L), eq(200L), eq("5001"), anyString(), anyLong());
    }

    @Test
    void updateBpmCardState_handlesOrSignProcessedByOther_andBumpsRev() {
        String pendingJson = JSONUtil.createObj()
                .set("type", "BPM_APPROVAL_CARD")
                .set("instanceId", "9001")
                .set("taskId", "8001")
                .set("cardState", "PENDING")
                .set("cardStateText", "待审批")
                .set("allowQuickApprove", true)
                .set("rev", 1)
                .toString();

        ImChatMessageDO msgActor = ImChatMessageDO.builder()
                .id(7001L).chatId(5001L).sequence(1L).rev(1L)
                .senderId(ImServiceAccountApi.OA_ASSISTANT_VIRTUAL_ID)
                .messageType(ImMessageTypeEnum.CUSTOM.getType())
                .content(pendingJson).extra(pendingJson)
                .build();
        ImChatMessageDO msgOther = ImChatMessageDO.builder()
                .id(7002L).chatId(5002L).sequence(1L).rev(1L)
                .senderId(ImServiceAccountApi.OA_ASSISTANT_VIRTUAL_ID)
                .messageType(ImMessageTypeEnum.CUSTOM.getType())
                .content(pendingJson).extra(pendingJson)
                .build();

        when(imChatMessageMapper.selectList(any())).thenReturn(List.of(msgActor, msgOther));
        when(imChatMapper.selectById(5001L)).thenReturn(ImChatDO.builder().id(5001L).singleUser1(200L).build());
        when(imChatMapper.selectById(5002L)).thenReturn(ImChatDO.builder().id(5002L).singleUser1(201L).build());
        when(cursorVersionService.allocateNextCursorVersion(eq(1L), anyLong())).thenReturn(11L);

        serviceAccountService.updateBpmCardState(ImBpmCardStateUpdateReqDTO.builder()
                .taskId(8001L)
                .instanceId(9001L)
                .actorUserId(200L)
                .processedBy("张三")
                .processedTime("2026-12-25 23:10")
                .cardState("APPROVED")
                .cardStateText("已同意")
                .build());

        ArgumentCaptor<ImChatMessageDO> updateCaptor = ArgumentCaptor.forClass(ImChatMessageDO.class);
        verify(imChatMessageMapper, times(2)).updateById(updateCaptor.capture());

        List<ImChatMessageDO> updates = updateCaptor.getAllValues();
        JSONObject actorUpdated = JSONUtil.parseObj(updates.get(0).getContent());
        assertEquals(2L, updates.get(0).getRev());
        assertEquals("APPROVED", actorUpdated.getStr("cardState"));
        assertEquals("已同意", actorUpdated.getStr("cardStateText"));
        assertFalse(actorUpdated.getBool("allowQuickApprove"));

        JSONObject otherUpdated = JSONUtil.parseObj(updates.get(1).getContent());
        assertEquals(2L, updates.get(1).getRev());
        assertEquals("PROCESSED_BY_OTHER", otherUpdated.getStr("cardState"));
        assertEquals("已由 张三 处理", otherUpdated.getStr("cardStateText"));
        assertFalse(otherUpdated.getBool("allowQuickApprove"));

        verify(messageSender, times(2)).sendToUserWithExtra(
                anyLong(), eq(MessageType.SYSTEM_NOTIFY), any(TextMessage.class),
                eq(ImServiceAccountApi.OA_ASSISTANT_VIRTUAL_ID), anyLong(), eq(0L), eq(1L),
                anyLong(), eq(1L), anyLong(), eq(11L), isNull(), contains("bpm_card_updated"));
        verify(imBadgeService).pushBadgeUpdate(200L);
        verify(imBadgeService).pushBadgeUpdate(201L);
    }

    @Test
    void badgeService_aggregatesWorkbenchTodoFromSpi() throws Exception {
        ImBadgeServiceImpl badgeService = new ImBadgeServiceImpl();
        var groupField = ImBadgeServiceImpl.class.getDeclaredField("imGroupService");
        groupField.setAccessible(true);
        groupField.set(badgeService, imGroupService);
        var spiField = ImBadgeServiceImpl.class.getDeclaredField("workbenchBpmSummarySpi");
        spiField.setAccessible(true);
        spiField.set(badgeService, workbenchBpmSummarySpi);

        when(imGroupService.getManagedPendingJoinRequestCount(200L)).thenReturn(2L);
        when(workbenchBpmSummarySpi.countPendingApproval(200L)).thenReturn(7L);

        List<MenuBadge> badges = badgeService.getMenuBadges(200L);
        assertEquals(3, badges.size());
        assertTrue(badges.stream().anyMatch(b -> "contactsGroupJoinRequest".equals(b.getMenuId()) && b.getBadgeCount() == 2));
        assertTrue(badges.stream().anyMatch(b -> "workbenchTodo".equals(b.getMenuId()) && b.getBadgeCount() == 7));
        assertTrue(badges.stream().anyMatch(b -> "workbenchBpmPending".equals(b.getMenuId()) && b.getBadgeCount() == 7));
    }

}
