package com.shengyu.module.system.service.im;

import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.websocket.core.protocol.BadgeUpdateMessage;
import com.shengyu.framework.websocket.core.protocol.ConversationBadge;
import com.shengyu.framework.websocket.core.protocol.MenuBadge;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.framework.websocket.core.session.NettySessionManager;
import com.shengyu.module.system.api.workbench.WorkbenchBpmSummarySpi;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import com.shengyu.module.system.controller.app.im.vo.badge.AppImBadgeRespVO;
import com.shengyu.module.system.controller.app.im.vo.badge.AppImConversationBadgeRespVO;
import com.shengyu.module.system.controller.app.im.vo.badge.AppImMenuBadgeRespVO;
import com.shengyu.module.system.service.notify.NotifyMessageService;
import com.shengyu.module.system.service.workbench.WorkbenchService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

/**
 * IM 角标 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class ImBadgeServiceImpl implements ImBadgeService {

    @Resource
    private NettyMessageSender messageSender;

    @Resource
    private NettySessionManager sessionManager;

    @Resource
    private ImConversationService conversationService;

    @Resource
    private ImGroupService imGroupService;

    @Autowired(required = false)
    private WorkbenchBpmSummarySpi workbenchBpmSummarySpi;

    @Autowired(required = false)
    @Lazy
    private WorkbenchService workbenchService;

    @Autowired(required = false)
    @Lazy
    private NotifyMessageService notifyMessageService;

    @Override
    public BadgeUpdateMessage getBadgeData(Long userId) {
        log.debug("[ImBadgeService] 获取用户角标数据, userId: {}", userId);

        // 1. 获取总未读数
        Integer totalUnread = conversationService.getTotalUnreadCount(userId);
        if (totalUnread == null) {
            totalUnread = 0;
        }

        // 2. 获取会话角标列表
        List<ConversationBadge> conversationBadges = conversationService.getConversationBadges(userId);

        // 3. 获取菜单角标列表
        List<MenuBadge> menuBadges = getMenuBadges(userId);

        // 4. 构建角标更新消息
        BadgeUpdateMessage badgeUpdate = BadgeUpdateMessage.newBuilder()
                .setUnreadCount(totalUnread)
                .addAllConversationBadges(conversationBadges)
                .addAllMenuBadges(menuBadges)
                .build();

        log.debug("[ImBadgeService] 角标数据: totalUnread={}, conversationCount={}, menuCount={}", 
                totalUnread, conversationBadges.size(), menuBadges.size());

        return badgeUpdate;
    }

    @Override
    public void pushBadgeUpdate(Long userId) {
        if (userId == null || !sessionManager.hasActiveSession(userId)) {
            return;
        }
        log.debug("[ImBadgeService] 推送角标更新, userId: {}", userId);

        try {
            // 1. 获取最新的角标数据
            BadgeUpdateMessage badgeUpdate = getBadgeData(userId);

            // 2. 推送到用户的所有在线设备
            messageSender.sendToUser(userId, MessageType.BADGE_UPDATE, badgeUpdate);

            log.debug("[ImBadgeService] 角标更新推送成功, userId: {}, totalUnread: {}",
                    userId, badgeUpdate.getUnreadCount());
        } catch (Exception e) {
            log.error("[ImBadgeService] 推送角标更新失败, userId: {}", userId, e);
        }
    }

    @Override
    public List<MenuBadge> getMenuBadges(Long userId) {
        List<MenuBadge> badges = new ArrayList<>();

        Long contactsPendingCount = imGroupService.getManagedPendingJoinRequestCount(userId);
        if (contactsPendingCount != null && contactsPendingCount > 0) {
            badges.add(MenuBadge.newBuilder()
                    .setMenuId("contactsGroupJoinRequest")
                    .setBadgeCount(Math.toIntExact(contactsPendingCount))
                    .build());
        }

        // 接入工作台待办 + 未读企业公告 + 未读站内信实时角标聚合
        int pendingBpm = 0;
        if (workbenchBpmSummarySpi != null && userId != null) {
            try {
                long pendingCount = workbenchBpmSummarySpi.countPendingApproval(userId);
                pendingBpm = (int) Math.min(Math.max(pendingCount, 0L), Integer.MAX_VALUE);
            } catch (Exception e) {
                log.warn("[ImBadgeService] 查询工作台待办角标失败, userId={}", userId, e);
            }
        }
        int unreadNotice = 0;
        if (workbenchService != null && userId != null) {
            try {
                unreadNotice = (int) Math.min(Math.max(workbenchService.countUnreadNotices(userId), 0L), Integer.MAX_VALUE);
            } catch (Exception e) {
                log.warn("[ImBadgeService] 查询未读公告角标失败, userId={}", userId, e);
            }
        }
        int unreadNotify = 0;
        if (notifyMessageService != null && userId != null) {
            try {
                Long raw = notifyMessageService.getUnreadNotifyMessageCount(userId, UserTypeEnum.ADMIN.getValue());
                if (raw != null) {
                    unreadNotify = (int) Math.min(Math.max(raw, 0L), Integer.MAX_VALUE);
                }
            } catch (Exception e) {
                log.warn("[ImBadgeService] 查询未读站内通知角标失败, userId={}", userId, e);
            }
        }
        int totalWorkbenchTodo = pendingBpm + unreadNotice + unreadNotify;
        if (totalWorkbenchTodo > 0) {
            badges.add(MenuBadge.newBuilder()
                    .setMenuId("workbenchTodo")
                    .setBadgeCount(totalWorkbenchTodo)
                    .build());
        }
        if (pendingBpm > 0) {
            badges.add(MenuBadge.newBuilder()
                    .setMenuId("workbenchBpmPending")
                    .setBadgeCount(pendingBpm)
                    .build());
        }
        if (unreadNotice > 0) {
            badges.add(MenuBadge.newBuilder()
                    .setMenuId("workbenchNoticeUnread")
                    .setBadgeCount(unreadNotice)
                    .build());
        }
        if (unreadNotify > 0) {
            badges.add(MenuBadge.newBuilder()
                    .setMenuId("workbenchNotifyUnread")
                    .setBadgeCount(unreadNotify)
                    .build());
        }

        return badges;
    }

    @Override
    public AppImBadgeRespVO getBadgeDataVO(Long userId) {
        BadgeUpdateMessage badgeUpdateMessage = getBadgeData(userId);

        AppImBadgeRespVO respVO = new AppImBadgeRespVO();
        respVO.setUnreadCount(badgeUpdateMessage.getUnreadCount());

        // 会话角标转换
        List<AppImConversationBadgeRespVO> conversationBadges = badgeUpdateMessage.getConversationBadgesList().stream()
                .map(item -> {
                    AppImConversationBadgeRespVO badge = new AppImConversationBadgeRespVO();
                    badge.setChatId(item.getConversationId());
                    badge.setUnreadCount(item.getUnreadCount());
                    return badge;
                })
                .collect(Collectors.toList());
        respVO.setConversationBadges(conversationBadges);

        // 菜单角标转换
        List<AppImMenuBadgeRespVO> menuBadges = badgeUpdateMessage.getMenuBadgesList().stream()
                .map(item -> {
                    AppImMenuBadgeRespVO badge = new AppImMenuBadgeRespVO();
                    badge.setMenuId(item.getMenuId());
                    badge.setBadgeCount(item.getBadgeCount());
                    return badge;
                })
                .collect(Collectors.toList());
        respVO.setMenuBadges(menuBadges);

        return respVO;
    }

    @Override
    public void pushIncrementalBadgeUpdate(Long userId, Long chatId, int newUnreadCount) {
        if (userId == null || !sessionManager.hasActiveSession(userId)) {
            return;
        }
        log.debug("[ImBadgeService] 增量推送角标, userId: {}, chatId: {}, unread: {}", 
                userId, chatId, newUnreadCount);
        
        try {
            // 构建增量角标
            ConversationBadge badge = ConversationBadge.newBuilder()
                    .setConversationId(chatId)
                    .setUnreadCount(newUnreadCount)
                    .build();
            
            // 获取总未读数 (仅用于 Tab 栏)
            Integer totalUnread = conversationService.getTotalUnreadCount(userId);
            
            // 构建角标更新消息，标记为增量推送
            BadgeUpdateMessage badgeUpdate = BadgeUpdateMessage.newBuilder()
                    .setUnreadCount(totalUnread != null ? totalUnread : 0)
                    .addConversationBadges(badge)
                    .setIncremental(true)
                    .build();
            
            messageSender.sendToUser(userId, MessageType.BADGE_UPDATE, badgeUpdate);
        } catch (Exception e) {
            log.error("[ImBadgeService] 增量推送角标失败, userId: {}, chatId: {}", 
                    userId, chatId, e);
        }
    }

}
