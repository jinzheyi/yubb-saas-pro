package com.shengyu.module.system.dal.mysql.im;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImChatMessageDO;
import com.shengyu.module.system.dal.dataobject.im.ImChatMessageTombstoneDO;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.dao.DataIntegrityViolationException;

import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

@Mapper
public interface ImChatMessageTombstoneMapper extends BaseMapperX<ImChatMessageTombstoneDO> {

    default int insertIgnore(Long tenantId, Long chatId, Long userId, Long messageId) {
        ImChatMessageTombstoneDO entity = new ImChatMessageTombstoneDO();
        entity.setTenantId(tenantId);
        entity.setChatId(chatId);
        entity.setUserId(userId);
        entity.setMessageId(messageId);
        entity.setDeletedAt(LocalDateTime.now());
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    default int insertIgnoreBatch(Long tenantId, Long userId, List<ImChatMessageDO> messages) {
        if (CollUtil.isEmpty(messages)) {
            return 0;
        }
        List<Long> msgIds = messages.stream().map(ImChatMessageDO::getId).filter(Objects::nonNull).toList();
        Set<Long> existingIds = selectDeletedMessageIdsByUserAndMessageIds(tenantId, userId, msgIds);
        LocalDateTime now = LocalDateTime.now();
        int inserted = 0;
        for (ImChatMessageDO msg : messages) {
            if (msg == null || msg.getId() == null || existingIds.contains(msg.getId())) {
                continue;
            }
            ImChatMessageTombstoneDO entity = new ImChatMessageTombstoneDO();
            entity.setTenantId(tenantId);
            entity.setChatId(msg.getChatId());
            entity.setUserId(userId);
            entity.setMessageId(msg.getId());
            entity.setDeletedAt(now);
            entity.setDeleted(false);
            try {
                inserted += insert(entity);
                existingIds.add(msg.getId());
            } catch (DataIntegrityViolationException ignore) {
                // 并发写入已被唯一约束幂等吸收
            }
        }
        return inserted;
    }

    default List<Long> selectDeletedMessageIds(Long tenantId, Long userId, Long chatId, List<Long> messageIds) {
        if (CollUtil.isEmpty(messageIds)) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<ImChatMessageTombstoneDO>()
                .select(ImChatMessageTombstoneDO::getMessageId)
                .eq(ImChatMessageTombstoneDO::getTenantId, tenantId)
                .eq(ImChatMessageTombstoneDO::getUserId, userId)
                .eq(ImChatMessageTombstoneDO::getChatId, chatId)
                .in(ImChatMessageTombstoneDO::getMessageId, messageIds))
                .stream()
                .map(ImChatMessageTombstoneDO::getMessageId)
                .collect(Collectors.toList());
    }

    /**
     * 检查消息是否已被用户删除（对我删除）
     */
    default boolean existsByUserIdAndMessageId(Long tenantId, Long userId, Long messageId) {
        return selectCount(new LambdaQueryWrapperX<ImChatMessageTombstoneDO>()
                .eq(ImChatMessageTombstoneDO::getTenantId, tenantId)
                .eq(ImChatMessageTombstoneDO::getUserId, userId)
                .eq(ImChatMessageTombstoneDO::getMessageId, messageId)) > 0;
    }

    /**
     * 检查消息是否已被用户删除（对我删除）- 自动获取租户ID
     */
    default boolean existsByUserIdAndMessageId(Long userId, Long messageId) {
        Long tenantId = com.shengyu.framework.tenant.core.context.TenantContextHolder.getTenantId();
        return existsByUserIdAndMessageId(tenantId != null ? tenantId : 0L, userId, messageId);
    }

    /**
     * 批量查询用户在给定消息 ID 集合中已删除的消息 ID（用于转发等批量可见性过滤）
     */
    default Set<Long> selectDeletedMessageIdsByUserAndMessageIds(Long tenantId, Long userId, Collection<Long> messageIds) {
        if (CollUtil.isEmpty(messageIds)) {
            return Collections.emptySet();
        }
        return selectList(new LambdaQueryWrapperX<ImChatMessageTombstoneDO>()
                .select(ImChatMessageTombstoneDO::getMessageId)
                .eq(ImChatMessageTombstoneDO::getTenantId, tenantId)
                .eq(ImChatMessageTombstoneDO::getUserId, userId)
                .in(ImChatMessageTombstoneDO::getMessageId, messageIds))
                .stream()
                .map(ImChatMessageTombstoneDO::getMessageId)
                .collect(Collectors.toSet());
    }

    /**
     * 批量查询用户在某会话中已删除的消息ID（用于搜索时过滤墓碑消息）
     */
    default Set<Long> selectMessageIdsByUserAndChat(Long tenantId, Long userId, Long chatId) {
        return selectList(new LambdaQueryWrapperX<ImChatMessageTombstoneDO>()
                .select(ImChatMessageTombstoneDO::getMessageId)
                .eq(ImChatMessageTombstoneDO::getTenantId, tenantId)
                .eq(ImChatMessageTombstoneDO::getUserId, userId)
                .eq(ImChatMessageTombstoneDO::getChatId, chatId))
                .stream()
                .map(ImChatMessageTombstoneDO::getMessageId)
                .collect(Collectors.toSet());
    }

}
