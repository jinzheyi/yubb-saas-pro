package com.shengyu.module.system.dal.mysql.im;

import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImConversationUserStateDO;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.dao.DataIntegrityViolationException;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.function.Consumer;
import java.util.function.Supplier;

@Mapper
public interface ImConversationUserStateMapper extends BaseMapperX<ImConversationUserStateDO> {

    default List<ImConversationUserStateDO> selectSyncList(Long tenantId, Long userId, Long cursorVersion, Integer limit) {
        int safeLimit = limit != null && limit > 0 ? limit : 100;
        return selectList(new LambdaQueryWrapperX<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getDeletedByUser, false)
                .gt(ImConversationUserStateDO::getCursorVersion, cursorVersion)
                .orderByAsc(ImConversationUserStateDO::getCursorVersion)
                .last("LIMIT " + safeLimit));
    }

    /**
     * 查询当前用户在租户业务库中的最大游标版本（跨 MySQL/PostgreSQL/DM8 兼容）
     */
    default long selectMaxCursorVersion(Long tenantId, Long userId) {
        ImConversationUserStateDO latest = selectOne(new LambdaQueryWrapperX<ImConversationUserStateDO>()
                .select(ImConversationUserStateDO::getCursorVersion)
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .orderByDesc(ImConversationUserStateDO::getCursorVersion)
                .last("LIMIT 1"));
        return latest != null && latest.getCursorVersion() != null ? latest.getCursorVersion() : 0L;
    }

    default List<ImConversationUserStateDO> selectListByUserIdAndChatIds(Long tenantId, Long userId, List<Long> chatIds) {
        if (CollUtil.isEmpty(chatIds)) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .in(ImConversationUserStateDO::getChatId, chatIds));
    }

    default ImConversationUserStateDO selectByTenantUserChat(Long tenantId, Long userId, Long chatId) {
        return selectOne(new LambdaQueryWrapperX<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getChatId, chatId));
    }

    /**
     * 跨数据库通用幂等 Upsert 骨架（MySQL 8 / PostgreSQL / 达梦 DM8 全兼容，并发唯一键冲突自动重试更新一次）
     */
    default int executeUpsert(Long tenantId, Long userId, Long chatId,
                              Supplier<ImConversationUserStateDO> insertSupplier,
                              Consumer<ImConversationUserStateDO> updateConsumer) {
        ImConversationUserStateDO existing = selectByTenantUserChat(tenantId, userId, chatId);
        if (existing != null) {
            updateConsumer.accept(existing);
            return updateById(existing);
        }
        ImConversationUserStateDO entity = insertSupplier.get();
        entity.setTenantId(tenantId);
        entity.setUserId(userId);
        entity.setChatId(chatId);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            ImConversationUserStateDO race = selectByTenantUserChat(tenantId, userId, chatId);
            if (race == null) {
                return 0;
            }
            updateConsumer.accept(race);
            return updateById(race);
        }
    }

    default int upsertAfterMessage(Long tenantId,
                                   Long chatId,
                                   Long userId,
                                   Long cursorVersion,
                                   Integer unreadDelta,
                                   Long lastReadSequence,
                                   LocalDateTime lastReadTime,
                                   Long lastMessageId,
                                   Long lastMessageSequence,
                                   Long lastMessageSenderId,
                                   Integer lastMessageType,
                                   String lastMessageContent,
                                   Boolean lastMessageHasAtMe,
                                   LocalDateTime lastMessageTime) {
        int delta = unreadDelta != null ? unreadDelta : 0;
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(Math.max(delta, 0));
            s.setLastReadSequence(lastReadSequence != null ? lastReadSequence : 0L);
            s.setLastReadTime(lastReadTime);
            s.setLastMessageId(lastMessageId);
            s.setLastMessageSequence(lastMessageSequence);
            s.setLastMessageSenderId(lastMessageSenderId);
            s.setLastMessageType(lastMessageType);
            s.setLastMessageContent(lastMessageContent);
            s.setLastMessageHasAtMe(lastMessageHasAtMe);
            s.setLastMessageTime(lastMessageTime);
            s.setIsPinned(false);
            s.setNoDisturb(false);
            s.setDeletedByUser(false);
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            int curUnread = existing.getUnreadCount() != null ? existing.getUnreadCount() : 0;
            existing.setUnreadCount(Math.max(curUnread + delta, 0));
            if (lastReadSequence != null) {
                long curRead = existing.getLastReadSequence() != null ? existing.getLastReadSequence() : 0L;
                existing.setLastReadSequence(Math.max(curRead, lastReadSequence));
            }
            if (lastReadTime != null) {
                existing.setLastReadTime(lastReadTime);
            }
            existing.setLastMessageId(lastMessageId);
            existing.setLastMessageSequence(lastMessageSequence);
            existing.setLastMessageSenderId(lastMessageSenderId);
            existing.setLastMessageType(lastMessageType);
            existing.setLastMessageContent(lastMessageContent);
            if (lastMessageHasAtMe != null) {
                existing.setLastMessageHasAtMe(lastMessageHasAtMe);
            }
            existing.setLastMessageTime(lastMessageTime);
            existing.setDeletedByUser(false);
        });
    }

    default int upsertAfterMessageForSender(Long tenantId,
                                            Long chatId,
                                            Long userId,
                                            Long cursorVersion,
                                            Long lastReadSequence,
                                            LocalDateTime lastReadTime,
                                            Long lastMessageId,
                                            Long lastMessageSequence,
                                            Long lastMessageSenderId,
                                            Integer lastMessageType,
                                            String lastMessageContent,
                                            Boolean lastMessageHasAtMe,
                                            LocalDateTime lastMessageTime) {
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(0);
            s.setLastReadSequence(lastReadSequence != null ? lastReadSequence : 0L);
            s.setLastReadTime(lastReadTime);
            s.setLastMessageId(lastMessageId);
            s.setLastMessageSequence(lastMessageSequence);
            s.setLastMessageSenderId(lastMessageSenderId);
            s.setLastMessageType(lastMessageType);
            s.setLastMessageContent(lastMessageContent);
            s.setLastMessageHasAtMe(lastMessageHasAtMe);
            s.setLastMessageTime(lastMessageTime);
            s.setIsPinned(false);
            s.setNoDisturb(false);
            s.setDeletedByUser(false);
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            existing.setUnreadCount(0);
            if (lastReadSequence != null) {
                long curRead = existing.getLastReadSequence() != null ? existing.getLastReadSequence() : 0L;
                existing.setLastReadSequence(Math.max(curRead, lastReadSequence));
            }
            if (lastReadTime != null) {
                existing.setLastReadTime(lastReadTime);
            }
            existing.setLastMessageId(lastMessageId);
            existing.setLastMessageSequence(lastMessageSequence);
            existing.setLastMessageSenderId(lastMessageSenderId);
            existing.setLastMessageType(lastMessageType);
            existing.setLastMessageContent(lastMessageContent);
            if (lastMessageHasAtMe != null) {
                existing.setLastMessageHasAtMe(lastMessageHasAtMe);
            }
            existing.setLastMessageTime(lastMessageTime);
            existing.setDeletedByUser(false);
        });
    }

    default int upsertInitConversation(Long tenantId,
                                       Long chatId,
                                       Long userId,
                                       Long cursorVersion,
                                       Integer unreadCount,
                                       Long lastReadSequence,
                                       LocalDateTime lastReadTime,
                                       Long lastMessageId,
                                       Long lastMessageSequence,
                                       Long lastMessageSenderId,
                                       Integer lastMessageType,
                                       String lastMessageContent,
                                       Boolean lastMessageHasAtMe,
                                       LocalDateTime lastMessageTime,
                                       Boolean isPinned,
                                       Boolean noDisturb,
                                       String draft) {
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(unreadCount != null ? unreadCount : 0);
            s.setLastReadSequence(lastReadSequence != null ? lastReadSequence : 0L);
            s.setLastReadTime(lastReadTime);
            s.setLastMessageId(lastMessageId);
            s.setLastMessageSequence(lastMessageSequence != null ? lastMessageSequence : 0L);
            s.setLastMessageSenderId(lastMessageSenderId);
            s.setLastMessageType(lastMessageType);
            s.setLastMessageContent(lastMessageContent);
            s.setLastMessageHasAtMe(lastMessageHasAtMe);
            s.setLastMessageTime(lastMessageTime);
            s.setIsPinned(Boolean.TRUE.equals(isPinned));
            s.setNoDisturb(Boolean.TRUE.equals(noDisturb));
            s.setDraft(draft);
            s.setDeletedByUser(false);
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            int curUnread = existing.getUnreadCount() != null ? existing.getUnreadCount() : 0;
            existing.setUnreadCount(Math.max(unreadCount != null ? unreadCount : 0, curUnread));
            long curRead = existing.getLastReadSequence() != null ? existing.getLastReadSequence() : 0L;
            existing.setLastReadSequence(Math.max(curRead, lastReadSequence != null ? lastReadSequence : 0L));
            if (lastReadTime != null) existing.setLastReadTime(lastReadTime);
            if (lastMessageId != null) existing.setLastMessageId(lastMessageId);
            long curMsgSeq = existing.getLastMessageSequence() != null ? existing.getLastMessageSequence() : 0L;
            existing.setLastMessageSequence(Math.max(curMsgSeq, lastMessageSequence != null ? lastMessageSequence : 0L));
            if (lastMessageSenderId != null) existing.setLastMessageSenderId(lastMessageSenderId);
            if (lastMessageType != null) existing.setLastMessageType(lastMessageType);
            if (lastMessageContent != null) existing.setLastMessageContent(lastMessageContent);
            if (lastMessageHasAtMe != null) existing.setLastMessageHasAtMe(lastMessageHasAtMe);
            if (lastMessageTime != null) existing.setLastMessageTime(lastMessageTime);
            if (isPinned != null) existing.setIsPinned(isPinned);
            if (noDisturb != null) existing.setNoDisturb(noDisturb);
            existing.setDraft(draft);
            existing.setDeletedByUser(false);
        });
    }

    default int upsertAfterRead(Long tenantId,
                                Long chatId,
                                Long userId,
                                Long cursorVersion,
                                Long lastReadSequence,
                                LocalDateTime lastReadTime,
                                Long lastMessageId,
                                Long lastMessageSequence,
                                Integer lastMessageType,
                                String lastMessageContent,
                                LocalDateTime lastMessageTime,
                                Boolean isPinned,
                                Boolean noDisturb,
                                String draft) {
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(0);
            s.setLastReadSequence(lastReadSequence != null ? lastReadSequence : 0L);
            s.setLastReadTime(lastReadTime);
            s.setLastMessageId(lastMessageId);
            s.setLastMessageSequence(lastMessageSequence != null ? lastMessageSequence : 0L);
            s.setLastMessageType(lastMessageType);
            s.setLastMessageContent(lastMessageContent);
            s.setLastMessageHasAtMe(false);
            s.setLastMessageTime(lastMessageTime);
            s.setIsPinned(Boolean.TRUE.equals(isPinned));
            s.setNoDisturb(Boolean.TRUE.equals(noDisturb));
            s.setDraft(draft);
            s.setDeletedByUser(false);
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            existing.setUnreadCount(0);
            long curRead = existing.getLastReadSequence() != null ? existing.getLastReadSequence() : 0L;
            long mergedRead = Math.max(curRead, lastReadSequence != null ? lastReadSequence : 0L);
            existing.setLastReadSequence(mergedRead);
            if (lastReadTime != null) existing.setLastReadTime(lastReadTime);
            if (lastMessageId != null) existing.setLastMessageId(lastMessageId);
            long curMsgSeq = existing.getLastMessageSequence() != null ? existing.getLastMessageSequence() : 0L;
            long mergedMsgSeq = Math.max(curMsgSeq, lastMessageSequence != null ? lastMessageSequence : 0L);
            existing.setLastMessageSequence(mergedMsgSeq);
            if (lastMessageType != null) existing.setLastMessageType(lastMessageType);
            if (lastMessageContent != null) existing.setLastMessageContent(lastMessageContent);
            if (mergedRead >= curMsgSeq) {
                existing.setLastMessageHasAtMe(false);
            }
            if (lastMessageTime != null) existing.setLastMessageTime(lastMessageTime);
            if (isPinned != null) existing.setIsPinned(isPinned);
            if (noDisturb != null) existing.setNoDisturb(noDisturb);
            existing.setDraft(draft);
            existing.setDeletedByUser(false);
        });
    }

    default int upsertAfterSettings(Long tenantId,
                                    Long chatId,
                                    Long userId,
                                    Long cursorVersion,
                                    Boolean isPinned,
                                    Boolean noDisturb,
                                    String draft) {
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(0);
            s.setLastReadSequence(0L);
            s.setLastMessageSequence(0L);
            s.setIsPinned(Boolean.TRUE.equals(isPinned));
            s.setNoDisturb(Boolean.TRUE.equals(noDisturb));
            s.setDraft(draft);
            s.setDeletedByUser(false);
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            if (isPinned != null) existing.setIsPinned(isPinned);
            if (noDisturb != null) existing.setNoDisturb(noDisturb);
            existing.setDraft(draft);
            existing.setDeletedByUser(false);
        });
    }

    default int upsertAfterDelete(Long tenantId,
                                  Long chatId,
                                  Long userId,
                                  Long cursorVersion,
                                  Boolean deletedByUser) {
        return executeUpsert(tenantId, userId, chatId, () -> {
            ImConversationUserStateDO s = new ImConversationUserStateDO();
            s.setCursorVersion(cursorVersion);
            s.setConversationVersion(1L);
            s.setUnreadCount(0);
            s.setLastReadSequence(0L);
            s.setLastMessageSequence(0L);
            s.setIsPinned(false);
            s.setNoDisturb(false);
            s.setDeletedByUser(Boolean.TRUE.equals(deletedByUser));
            return s;
        }, existing -> {
            existing.setCursorVersion(cursorVersion);
            existing.setConversationVersion((existing.getConversationVersion() != null ? existing.getConversationVersion() : 0L) + 1L);
            existing.setDeletedByUser(Boolean.TRUE.equals(deletedByUser));
        });
    }

    default int updateGroupMemberStatus(Long tenantId, Long userId, Long chatId, Integer groupMemberStatus, LocalDateTime leftAt, Long cursorVersion) {
        return update(null, new LambdaUpdateWrapper<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getChatId, chatId)
                .eq(ImConversationUserStateDO::getDeleted, false)
                .set(ImConversationUserStateDO::getGroupMemberStatus, groupMemberStatus)
                .set(ImConversationUserStateDO::getLeftAt, leftAt)
                .set(cursorVersion != null, ImConversationUserStateDO::getCursorVersion, cursorVersion));
    }

    default int restoreGroupMemberStatus(Long tenantId, Long userId, Long chatId, Long cursorVersion) {
        return update(null, new LambdaUpdateWrapper<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getChatId, chatId)
                .eq(ImConversationUserStateDO::getDeleted, false)
                .set(ImConversationUserStateDO::getGroupMemberStatus, 0)
                .set(ImConversationUserStateDO::getLeftAt, null)
                .set(cursorVersion != null, ImConversationUserStateDO::getCursorVersion, cursorVersion));
    }

    default int saveSnapshotData(Long tenantId, Long userId, Long chatId, String snapshotData) {
        return update(null, new LambdaUpdateWrapper<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getChatId, chatId)
                .eq(ImConversationUserStateDO::getDeleted, false)
                .set(ImConversationUserStateDO::getSnapshotData, snapshotData));
    }

    default int batchSaveSnapshotData(Long tenantId, List<Long> userIds, Long chatId, String snapshotData) {
        if (userIds == null || userIds.isEmpty()) {
            return 0;
        }
        return update(null, new LambdaUpdateWrapper<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .in(ImConversationUserStateDO::getUserId, userIds)
                .eq(ImConversationUserStateDO::getChatId, chatId)
                .eq(ImConversationUserStateDO::getDeleted, false)
                .set(ImConversationUserStateDO::getSnapshotData, snapshotData));
    }

    default int cleanGroupSnapshotAndStatus(Long tenantId, Long userId, Long chatId) {
        return update(null, new LambdaUpdateWrapper<ImConversationUserStateDO>()
                .eq(ImConversationUserStateDO::getTenantId, tenantId)
                .eq(ImConversationUserStateDO::getUserId, userId)
                .eq(ImConversationUserStateDO::getChatId, chatId)
                .eq(ImConversationUserStateDO::getDeleted, false)
                .set(ImConversationUserStateDO::getGroupMemberStatus, 0)
                .set(ImConversationUserStateDO::getLeftAt, null)
                .set(ImConversationUserStateDO::getSnapshotData, null));
    }

}
