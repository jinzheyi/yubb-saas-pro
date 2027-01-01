package com.shengyu.module.system.service.im;

import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.websocket.core.protocol.BadgeUpdateMessage;
import com.shengyu.framework.websocket.core.protocol.MenuBadge;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.framework.websocket.core.session.NettySessionManager;
import com.shengyu.module.system.api.plug.PlugTenantApi;
import com.shengyu.module.system.api.workbench.WorkbenchBpmSummarySpi;
import com.shengyu.module.system.service.notify.NotifyMessageService;
import com.shengyu.module.system.service.workbench.WorkbenchService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ImBadgeServiceImplTest {

    @InjectMocks
    private ImBadgeServiceImpl imBadgeService;

    @Mock
    private NettyMessageSender messageSender;

    @Mock
    private NettySessionManager sessionManager;

    @Mock
    private ImConversationService conversationService;

    @Mock
    private ImGroupService imGroupService;

    @Mock
    private WorkbenchBpmSummarySpi workbenchBpmSummarySpi;

    @Mock
    private WorkbenchService workbenchService;

    @Mock
    private NotifyMessageService notifyMessageService;

    @Mock
    private PlugTenantApi plugTenantApi;

    @Test
    void getMenuBadges_separatesStrongApprovalFromWeakNoticeAndNotify() {
        Long userId = 1001L;
        when(imGroupService.getManagedPendingJoinRequestCount(userId)).thenReturn(2L);
        when(plugTenantApi.hasAllPlugApp(userId, "BPM")).thenReturn(true);
        when(workbenchBpmSummarySpi.countPendingApproval(userId)).thenReturn(3L);
        when(workbenchService.countUnreadNotices(userId)).thenReturn(8L);
        when(notifyMessageService.getUnreadNotifyMessageCount(userId, UserTypeEnum.ADMIN.getValue())).thenReturn(5L);

        List<MenuBadge> badges = imBadgeService.getMenuBadges(userId);
        Map<String, Integer> map = badges.stream()
                .collect(Collectors.toMap(MenuBadge::getMenuId, MenuBadge::getBadgeCount));

        assertEquals(2, map.get("contactsGroupJoinRequest"));
        // 强待办仅统计待我审批，不得将未读公告/站内信累加进去
        assertEquals(3, map.get("workbenchTodo"));
        assertEquals(3, map.get("workbenchBpmPending"));
        // 弱提醒独立下发，供端侧在无待审批时降级渲染小红点
        assertEquals(8, map.get("workbenchNoticeUnread"));
        assertEquals(5, map.get("workbenchNotifyUnread"));
    }

    @Test
    void getMenuBadges_hidesBpmCountWhenPluginNotAllowed() {
        Long userId = 1002L;
        when(imGroupService.getManagedPendingJoinRequestCount(userId)).thenReturn(0L);
        when(plugTenantApi.hasAllPlugApp(userId, "BPM")).thenReturn(false);
        when(workbenchService.countUnreadNotices(userId)).thenReturn(4L);
        when(notifyMessageService.getUnreadNotifyMessageCount(userId, UserTypeEnum.ADMIN.getValue())).thenReturn(0L);

        List<MenuBadge> badges = imBadgeService.getMenuBadges(userId);
        Map<String, Integer> map = badges.stream()
                .collect(Collectors.toMap(MenuBadge::getMenuId, MenuBadge::getBadgeCount));

        assertFalse(map.containsKey("workbenchTodo"));
        assertFalse(map.containsKey("workbenchBpmPending"));
        assertEquals(4, map.get("workbenchNoticeUnread"));
    }

    @Test
    void pushIncrementalBadgeUpdate_usesAuthoritativeDbUnreadCountInsteadOfHintOne() {
        Long userId = 2001L;
        Long chatId = 3001L;
        when(sessionManager.hasActiveSession(userId)).thenReturn(true);
        when(conversationService.getConversationUnreadCount(userId, chatId)).thenReturn(6);
        when(conversationService.getTotalUnreadCount(userId)).thenReturn(11);

        imBadgeService.pushIncrementalBadgeUpdate(userId, chatId, 1);

        ArgumentCaptor<BadgeUpdateMessage> captor = ArgumentCaptor.forClass(BadgeUpdateMessage.class);
        verify(messageSender).sendToUser(eq(userId), eq(MessageType.BADGE_UPDATE), captor.capture());

        BadgeUpdateMessage pushed = captor.getValue();
        assertTrue(pushed.getIncremental());
        assertEquals(11, pushed.getUnreadCount());
        assertEquals(1, pushed.getConversationBadgesCount());
        assertEquals(chatId, pushed.getConversationBadges(0).getConversationId());
        assertEquals(6, pushed.getConversationBadges(0).getUnreadCount());
    }
}
