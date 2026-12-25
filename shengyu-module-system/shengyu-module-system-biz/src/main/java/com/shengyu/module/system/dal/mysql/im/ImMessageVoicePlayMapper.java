package com.shengyu.module.system.dal.mysql.im;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImMessageVoicePlayDO;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.dao.DataIntegrityViolationException;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.stream.Collectors;

@Mapper
public interface ImMessageVoicePlayMapper extends BaseMapperX<ImMessageVoicePlayDO> {

    default int insertIgnore(Long tenantId, Long chatId, Long messageId, Long userId) {
        ImMessageVoicePlayDO entity = new ImMessageVoicePlayDO();
        entity.setTenantId(tenantId);
        entity.setChatId(chatId);
        entity.setMessageId(messageId);
        entity.setUserId(userId);
        entity.setPlayedTime(LocalDateTime.now());
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    default List<Long> selectPlayedMessageIds(Long tenantId, Long userId, Long chatId, List<Long> messageIds) {
        if (CollUtil.isEmpty(messageIds)) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<ImMessageVoicePlayDO>()
                .select(ImMessageVoicePlayDO::getMessageId)
                .eq(ImMessageVoicePlayDO::getTenantId, tenantId)
                .eq(ImMessageVoicePlayDO::getUserId, userId)
                .eq(chatId != null, ImMessageVoicePlayDO::getChatId, chatId)
                .in(ImMessageVoicePlayDO::getMessageId, messageIds))
                .stream()
                .map(ImMessageVoicePlayDO::getMessageId)
                .collect(Collectors.toList());
    }

    default int deleteExpiredByPlayedTime(LocalDateTime expireBefore, int limit) {
        int safeLimit = Math.max(1, limit);
        List<Long> ids = selectList(new LambdaQueryWrapperX<ImMessageVoicePlayDO>()
                .select(ImMessageVoicePlayDO::getId)
                .lt(ImMessageVoicePlayDO::getPlayedTime, expireBefore)
                .orderByAsc(ImMessageVoicePlayDO::getPlayedTime)
                .last("LIMIT " + safeLimit))
                .stream()
                .map(ImMessageVoicePlayDO::getId)
                .collect(Collectors.toList());
        if (ids.isEmpty()) {
            return 0;
        }
        return deleteByIds(ids);
    }

}
