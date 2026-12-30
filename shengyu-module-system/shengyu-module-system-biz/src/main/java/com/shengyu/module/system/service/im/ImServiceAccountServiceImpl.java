package com.shengyu.module.system.service.im;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.IdUtil;
import cn.hutool.core.util.StrUtil;
import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.module.system.api.im.ImServiceAccountApi;
import com.shengyu.module.system.api.im.dto.ImBpmCardPushReqDTO;
import com.shengyu.module.system.api.im.dto.ImBpmCardStateUpdateReqDTO;
import com.shengyu.module.system.dal.dataobject.im.ImChatDO;
import com.shengyu.module.system.dal.dataobject.im.ImChatMessageDO;
import com.shengyu.module.system.dal.dataobject.im.ImChatUserDO;
import com.shengyu.module.system.dal.dataobject.im.ImConversationUserStateDO;
import com.shengyu.module.system.dal.mysql.im.ImChatMapper;
import com.shengyu.module.system.dal.mysql.im.ImChatMessageMapper;
import com.shengyu.module.system.dal.mysql.im.ImChatUserMapper;
import com.shengyu.module.system.dal.mysql.im.ImConversationUserStateMapper;
import com.shengyu.module.system.enums.im.ImConversationTypeEnum;
import com.shengyu.module.system.enums.im.ImMessageTypeEnum;
import com.shengyu.module.system.service.im.push.ImPushDispatcher;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * IM 办公助手服务号（chat_type=3, service_code=oa_assistant）推送与卡片原位刷新实现
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class ImServiceAccountServiceImpl implements ImServiceAccountApi {

    private static final String OA_ASSISTANT_NAME = "办公助手";

    @Resource
    private ImChatMapper imChatMapper;
    @Resource
    private ImChatUserMapper imChatUserMapper;
    @Resource
    private ImChatMessageMapper imChatMessageMapper;
    @Resource
    private ImConversationUserStateMapper conversationUserStateMapper;
    @Resource
    private ImCursorVersionService cursorVersionService;
    @Resource
    private NettyMessageSender messageSender;
    @Resource
    private ImBadgeService imBadgeService;
    @Autowired(required = false)
    private ImPushDispatcher imPushDispatcher;

    @Override
    public void pushBpmCard(ImBpmCardPushReqDTO reqDTO) {
        if (reqDTO == null || CollUtil.isEmpty(reqDTO.getTargetUserIds())) {
            return;
        }
        Long tenantId = resolveTenantId();
        Set<Long> uniqueUsers = new LinkedHashSet<>();
        for (Long uid : reqDTO.getTargetUserIds()) {
            if (uid != null && uid > 0) {
                uniqueUsers.add(uid);
            }
        }
        if (uniqueUsers.isEmpty()) {
            return;
        }

        JSONObject cardPayload = buildCardPayload(reqDTO);
        String payloadJson = cardPayload.toString();
        String preview = buildSummaryPreview(reqDTO);
        LocalDateTime now = LocalDateTime.now();
        long sentAtMs = System.currentTimeMillis();

        for (Long userId : uniqueUsers) {
            try {
                ImChatDO chat = getOrCreateOaAssistantChat(tenantId, userId);
                Long chatId = chat.getId();
                Long sequence = imChatMapper.nextSequence(chatId);
                Long messageId = IdUtil.getSnowflakeNextId();
                long rev = 1L;

                JSONObject extraObj = JSONUtil.parseObj(payloadJson);
                extraObj.set("rev", rev);
                extraObj.set("chatId", String.valueOf(chatId));
                extraObj.set("conversationType", ImConversationTypeEnum.SERVICE_ACCOUNT.getType());
                extraObj.set("serviceCode", SERVICE_CODE_OA_ASSISTANT);
                String extraJson = extraObj.toString();

                ImChatMessageDO message = ImChatMessageDO.builder()
                        .id(messageId)
                        .chatId(chatId)
                        .sequence(sequence)
                        .senderId(OA_ASSISTANT_VIRTUAL_ID)
                        .messageType(ImMessageTypeEnum.CUSTOM.getType())
                        .content(payloadJson)
                        .extra(extraJson)
                        .sendTime(now)
                        .rev(rev)
                        .status(0)
                        .build();
                message.setTenantId(tenantId);
                imChatMessageMapper.insert(message);

                // 更新 im_chat_user（首次默认置顶）与 im_conversation_user_state
                Long cursorVersion = cursorVersionService.allocateNextCursorVersion(tenantId, userId);
                upsertChatUserAndState(tenantId, userId, chatId, messageId, sequence, preview, now, cursorVersion);

                // 实时推送 CUSTOM(106) 卡片消息至在线设备
                TextMessage wsBody = TextMessage.newBuilder().setContent(payloadJson).build();
                messageSender.sendToUserWithFullInfo(
                        userId,
                        MessageType.CUSTOM,
                        wsBody,
                        OA_ASSISTANT_VIRTUAL_ID,
                        OA_ASSISTANT_NAME,
                        "",
                        userId,
                        0L,
                        tenantId,
                        messageId,
                        sequence,
                        chatId,
                        cursorVersion,
                        sequence,
                        extraJson
                );

                // 推送实时角标（消息未读 + workbenchTodo）
                imBadgeService.pushBadgeUpdate(userId);

                // 下发 SYSTEM_NOTIFY(action="bpm_card_updated") 通知多端立即刷新工作台待办数与审批列表
                // 必须携带 rev、cardStateText 与 allowQuickApprove，避免客户端在卡片刚送达时误覆盖快捷审批按钮状态
                String notifyJson = JSONUtil.createObj()
                        .set("action", "bpm_card_updated")
                        .set("rev", rev)
                        .set("instanceId", reqDTO.getInstanceId() != null ? String.valueOf(reqDTO.getInstanceId()) : "")
                        .set("taskId", reqDTO.getTaskId() != null ? String.valueOf(reqDTO.getTaskId()) : "")
                        .set("cardState", reqDTO.getCardState())
                        .set("cardStateText", reqDTO.getCardStateText())
                        .set("allowQuickApprove", Boolean.TRUE.equals(reqDTO.getAllowQuickApprove()))
                        .toString();
                messageSender.sendToUserWithExtra(
                        userId,
                        MessageType.SYSTEM_NOTIFY,
                        TextMessage.newBuilder().setContent(notifyJson).build(),
                        OA_ASSISTANT_VIRTUAL_ID,
                        userId,
                        0L,
                        tenantId,
                        null,
                        null,
                        chatId,
                        null,
                        null,
                        notifyJson
                );

                // 离线推送 FCM（best effort）
                if (imPushDispatcher != null) {
                    try {
                        imPushDispatcher.dispatchMessage(
                                tenantId, userId, String.valueOf(chatId), String.valueOf(messageId), sentAtMs);
                    } catch (Exception pushEx) {
                        log.debug("[ImServiceAccount] FCM 推送忽略, userId={}, msgId={}", userId, messageId, pushEx);
                    }
                }
            } catch (Exception e) {
                log.warn("[ImServiceAccount] 推送办公助手卡片失败, userId={}, instanceId={}, taskId={}",
                        userId, reqDTO.getInstanceId(), reqDTO.getTaskId(), e);
            }
        }
    }

    @Override
    public void updateBpmCardState(ImBpmCardStateUpdateReqDTO reqDTO) {
        if (reqDTO == null || (reqDTO.getTaskId() == null && reqDTO.getInstanceId() == null)) {
            return;
        }
        Long tenantId = resolveTenantId();
        String token = reqDTO.getTaskId() != null
                ? "\"taskId\":\"" + reqDTO.getTaskId() + "\""
                : "\"instanceId\":\"" + reqDTO.getInstanceId() + "\"";

        List<ImChatMessageDO> messages = imChatMessageMapper.selectList(
                new LambdaQueryWrapperX<ImChatMessageDO>()
                        .eq(ImChatMessageDO::getSenderId, OA_ASSISTANT_VIRTUAL_ID)
                        .eq(ImChatMessageDO::getMessageType, ImMessageTypeEnum.CUSTOM.getType())
                        .like(ImChatMessageDO::getContent, token)
                        .orderByDesc(ImChatMessageDO::getId)
                        .last("LIMIT 50")
        );

        Set<Long> badgeRefreshUsers = new LinkedHashSet<>();
        if (CollUtil.isNotEmpty(reqDTO.getAffectedUserIds())) {
            badgeRefreshUsers.addAll(reqDTO.getAffectedUserIds());
        }
        if (reqDTO.getActorUserId() != null && reqDTO.getActorUserId() > 0) {
            badgeRefreshUsers.add(reqDTO.getActorUserId());
        }

        if (CollUtil.isNotEmpty(messages)) {
            for (ImChatMessageDO msg : messages) {
                try {
                    JSONObject contentObj = JSONUtil.parseObj(msg.getContent());
                    if (!"BPM_APPROVAL_CARD".equalsIgnoreCase(contentObj.getStr("type", ""))) {
                        continue;
                    }
                    ImChatDO chat = imChatMapper.selectById(msg.getChatId());
                    if (chat == null || chat.getSingleUser1() == null) {
                        continue;
                    }
                    Long ownerUserId = chat.getSingleUser1();
                    badgeRefreshUsers.add(ownerUserId);

                    // 或签防呆：操作人展示真实终态，其余同节点待办人展示 PROCESSED_BY_OTHER
                    boolean isActor = reqDTO.getActorUserId() == null
                            || Objects.equals(ownerUserId, reqDTO.getActorUserId())
                            || "REVOKED".equalsIgnoreCase(reqDTO.getCardState());
                    String effectiveState = isActor ? reqDTO.getCardState() : "PROCESSED_BY_OTHER";
                    String effectiveStateText = isActor
                            ? reqDTO.getCardStateText()
                            : (StrUtil.isNotBlank(reqDTO.getProcessedBy())
                                ? "已由 " + reqDTO.getProcessedBy() + " 处理"
                                : "他人已处理");

                    long nextRev = (msg.getRev() != null ? msg.getRev() : 1L) + 1L;
                    contentObj.set("cardState", effectiveState);
                    contentObj.set("cardStateText", effectiveStateText);
                    contentObj.set("processedBy", StrUtil.nullToEmpty(reqDTO.getProcessedBy()));
                    contentObj.set("processedTime", StrUtil.nullToEmpty(reqDTO.getProcessedTime()));
                    contentObj.set("allowQuickApprove", false);
                    contentObj.set("rev", nextRev);

                    String updatedContent = contentObj.toString();
                    JSONObject updatedExtra = StrUtil.isNotBlank(msg.getExtra())
                            ? JSONUtil.parseObj(msg.getExtra()) : JSONUtil.createObj();
                    updatedExtra.set("cardState", effectiveState);
                    updatedExtra.set("cardStateText", effectiveStateText);
                    updatedExtra.set("processedBy", StrUtil.nullToEmpty(reqDTO.getProcessedBy()));
                    updatedExtra.set("processedTime", StrUtil.nullToEmpty(reqDTO.getProcessedTime()));
                    updatedExtra.set("allowQuickApprove", false);
                    updatedExtra.set("rev", nextRev);

                    ImChatMessageDO updateDO = new ImChatMessageDO();
                    updateDO.setId(msg.getId());
                    updateDO.setContent(updatedContent);
                    updateDO.setExtra(updatedExtra.toString());
                    updateDO.setRev(nextRev);
                    imChatMessageMapper.updateById(updateDO);

                    // 下发 SYSTEM_NOTIFY(200, action="bpm_card_updated", rev+1) 多端原位更新卡片
                    JSONObject notifyPayload = JSONUtil.createObj()
                            .set("action", "bpm_card_updated")
                            .set("chatId", String.valueOf(msg.getChatId()))
                            .set("messageId", String.valueOf(msg.getId()))
                            .set("rev", nextRev)
                            .set("taskId", reqDTO.getTaskId() != null ? String.valueOf(reqDTO.getTaskId()) : contentObj.getStr("taskId", ""))
                            .set("instanceId", reqDTO.getInstanceId() != null ? String.valueOf(reqDTO.getInstanceId()) : contentObj.getStr("instanceId", ""))
                            .set("cardState", effectiveState)
                            .set("cardStateText", effectiveStateText)
                            .set("processedBy", StrUtil.nullToEmpty(reqDTO.getProcessedBy()))
                            .set("processedTime", StrUtil.nullToEmpty(reqDTO.getProcessedTime()))
                            .set("allowQuickApprove", false);
                    String notifyJson = notifyPayload.toString();
                    Long cursorVersion = cursorVersionService.allocateNextCursorVersion(tenantId, ownerUserId);
                    TextMessage wsBody = TextMessage.newBuilder().setContent(notifyJson).build();
                    messageSender.sendToUserWithExtra(
                            ownerUserId,
                            MessageType.SYSTEM_NOTIFY,
                            wsBody,
                            OA_ASSISTANT_VIRTUAL_ID,
                            ownerUserId,
                            0L,
                            tenantId,
                            msg.getId(),
                            msg.getSequence(),
                            msg.getChatId(),
                            cursorVersion,
                            null,
                            notifyJson
                    );
                } catch (Exception e) {
                    log.warn("[ImServiceAccount] 原位更新审批卡片失败, messageId={}", msg.getId(), e);
                }
            }
        }

        pushWorkbenchBadge(badgeRefreshUsers);
    }

    @Override
    public void pushWorkbenchBadge(Collection<Long> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return;
        }
        Set<Long> unique = new LinkedHashSet<>();
        for (Long uid : userIds) {
            if (uid != null && uid > 0) {
                unique.add(uid);
            }
        }
        Long tenantId = TenantContextHolder.getTenantId();
        for (Long uid : unique) {
            try {
                imBadgeService.pushBadgeUpdate(uid);
                String notifyJson = JSONUtil.createObj()
                        .set("action", "bpm_card_updated")
                        .toString();
                messageSender.sendToUserWithExtra(
                        uid,
                        MessageType.SYSTEM_NOTIFY,
                        TextMessage.newBuilder().setContent(notifyJson).build(),
                        OA_ASSISTANT_VIRTUAL_ID,
                        uid,
                        0L,
                        tenantId,
                        null,
                        null,
                        null,
                        null,
                        null,
                        notifyJson
                );
            } catch (Exception e) {
                log.debug("[ImServiceAccount] 推送工作台角标失败, userId={}", uid, e);
            }
        }
    }

    private ImChatDO getOrCreateOaAssistantChat(Long tenantId, Long userId) {
        ImChatDO existing = imChatMapper.selectServiceAccountChat(userId, SERVICE_CODE_OA_ASSISTANT);
        if (existing != null) {
            return existing;
        }
        Long newChatId = IdUtil.getSnowflakeNextId();
        imChatMapper.insertServiceAccountChatIfAbsent(tenantId, newChatId, userId, SERVICE_CODE_OA_ASSISTANT, 1);
        ImChatDO created = imChatMapper.selectServiceAccountChat(userId, SERVICE_CODE_OA_ASSISTANT);
        return created != null ? created : ImChatDO.builder()
                .id(newChatId)
                .chatType(ImConversationTypeEnum.SERVICE_ACCOUNT.getType())
                .serviceCode(SERVICE_CODE_OA_ASSISTANT)
                .singleUser1(userId)
                .singleUser2(OA_ASSISTANT_VIRTUAL_ID)
                .lastSequence(0L)
                .status(1)
                .build();
    }

    private void upsertChatUserAndState(Long tenantId, Long userId, Long chatId,
                                        Long messageId, Long sequence, String preview,
                                        LocalDateTime now, Long cursorVersion) {
        ImChatUserDO chatUser = imChatUserMapper.selectAnyByUserIdAndChatId(userId, chatId);
        int nextUnread;
        boolean pinned;
        boolean noDisturb;
        if (chatUser == null) {
            nextUnread = 1;
            pinned = true; // 办公助手首次触达默认置顶
            noDisturb = false;
            ImChatUserDO created = ImChatUserDO.builder()
                    .chatId(chatId)
                    .userId(userId)
                    .unreadCount(nextUnread)
                    .lastReadMessageId(0L)
                    .lastReadSequence(0L)
                    .lastMessageId(messageId)
                    .lastMessageSequence(sequence)
                    .lastMessageSenderId(OA_ASSISTANT_VIRTUAL_ID)
                    .lastMessageType(ImMessageTypeEnum.CUSTOM.getType())
                    .lastMessageContent(preview)
                    .lastMessageTime(now)
                    .isPinned(pinned)
                    .noDisturb(noDisturb)
                    .deletedByUser(false)
                    .build();
            created.setTenantId(tenantId);
            imChatUserMapper.insertIgnore(created);
        } else {
            nextUnread = (chatUser.getUnreadCount() != null ? chatUser.getUnreadCount() : 0) + 1;
            pinned = Boolean.TRUE.equals(chatUser.getIsPinned());
            noDisturb = Boolean.TRUE.equals(chatUser.getNoDisturb());
            ImChatUserDO update = new ImChatUserDO();
            update.setId(chatUser.getId());
            update.setUnreadCount(nextUnread);
            update.setLastMessageId(messageId);
            update.setLastMessageSequence(sequence);
            update.setLastMessageSenderId(OA_ASSISTANT_VIRTUAL_ID);
            update.setLastMessageType(ImMessageTypeEnum.CUSTOM.getType());
            update.setLastMessageContent(preview);
            update.setLastMessageTime(now);
            update.setDeletedByUser(false);
            imChatUserMapper.updateById(update);
        }

        final int unreadFinal = nextUnread;
        final boolean pinnedFinal = pinned;
        final boolean noDisturbFinal = noDisturb;
        conversationUserStateMapper.executeUpsert(
                tenantId,
                userId,
                chatId,
                () -> {
                    ImConversationUserStateDO s = ImConversationUserStateDO.builder()
                            .chatId(chatId)
                            .userId(userId)
                            .cursorVersion(cursorVersion)
                            .conversationVersion(sequence)
                            .unreadCount(unreadFinal)
                            .lastReadSequence(0L)
                            .lastMessageId(messageId)
                            .lastMessageSequence(sequence)
                            .lastMessageSenderId(OA_ASSISTANT_VIRTUAL_ID)
                            .lastMessageType(ImMessageTypeEnum.CUSTOM.getType())
                            .lastMessageContent(preview)
                            .lastMessageHasAtMe(false)
                            .lastMessageTime(now)
                            .isPinned(pinnedFinal)
                            .noDisturb(noDisturbFinal)
                            .deletedByUser(false)
                            .build();
                    s.setTenantId(tenantId);
                    return s;
                },
                existing -> {
                    existing.setCursorVersion(cursorVersion);
                    existing.setConversationVersion(sequence);
                    existing.setUnreadCount(unreadFinal);
                    existing.setLastMessageId(messageId);
                    existing.setLastMessageSequence(sequence);
                    existing.setLastMessageSenderId(OA_ASSISTANT_VIRTUAL_ID);
                    existing.setLastMessageType(ImMessageTypeEnum.CUSTOM.getType());
                    existing.setLastMessageContent(preview);
                    existing.setLastMessageTime(now);
                    existing.setDeletedByUser(false);
                }
        );
    }

    private JSONObject buildCardPayload(ImBpmCardPushReqDTO req) {
        String type = StrUtil.blankToDefault(req.getCardType(), "BPM_APPROVAL_CARD").toUpperCase();
        JSONObject obj = JSONUtil.createObj()
                .set("type", type)
                .set("cardType", type)
                .set("rev", 1)
                .set("instanceId", req.getInstanceId() != null ? String.valueOf(req.getInstanceId()) : "")
                .set("taskId", req.getTaskId() != null ? String.valueOf(req.getTaskId()) : "")
                .set("processName", StrUtil.blankToDefault(req.getProcessName(), "审批流程"))
                .set("title", StrUtil.blankToDefault(req.getTitle(), StrUtil.blankToDefault(req.getProcessName(), "审批任务")))
                .set("applicantName", StrUtil.nullToEmpty(req.getApplicantName()))
                .set("nodeName", StrUtil.nullToEmpty(req.getNodeName()))
                .set("urgent", Boolean.TRUE.equals(req.getUrgent()))
                .set("fields", req.getFields() != null ? req.getFields() : List.of())
                .set("cardState", StrUtil.blankToDefault(req.getCardState(), "PENDING"))
                .set("cardStateText", StrUtil.blankToDefault(req.getCardStateText(), "待审批"))
                .set("allowQuickApprove", Boolean.TRUE.equals(req.getAllowQuickApprove()))
                .set("hasRequiredSubForm", Boolean.TRUE.equals(req.getHasRequiredSubForm()))
                .set("hasRequiredEditableField", Boolean.TRUE.equals(req.getHasRequiredEditableField()))
                .set("expireTime", StrUtil.nullToEmpty(req.getExpireTime()))
                .set("remark", StrUtil.nullToEmpty(req.getRemark()));
        return obj;
    }

    private String buildSummaryPreview(ImBpmCardPushReqDTO req) {
        if (StrUtil.isNotBlank(req.getSummaryPreview())) {
            return req.getSummaryPreview();
        }
        String title = StrUtil.blankToDefault(req.getTitle(), StrUtil.blankToDefault(req.getProcessName(), "审批任务"));
        String stateText = StrUtil.blankToDefault(req.getCardStateText(), "待审批");
        return "[" + stateText + "] " + title;
    }

    private Long resolveTenantId() {
        Long tenantId = TenantContextHolder.getTenantId();
        return tenantId != null ? tenantId : 0L;
    }

}
