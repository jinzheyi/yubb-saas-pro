package com.shengyu.module.system.dal.mysql.im;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImChatClearWatermarkDO;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.dao.DataIntegrityViolationException;

import java.time.LocalDateTime;

@Mapper
public interface ImChatClearWatermarkMapper extends BaseMapperX<ImChatClearWatermarkDO> {

    default Long selectClearSequence(Long tenantId, Long userId, Long chatId) {
        ImChatClearWatermarkDO row = selectOne(new LambdaQueryWrapperX<ImChatClearWatermarkDO>()
                .select(ImChatClearWatermarkDO::getClearSequence)
                .eq(ImChatClearWatermarkDO::getTenantId, tenantId)
                .eq(ImChatClearWatermarkDO::getUserId, userId)
                .eq(ImChatClearWatermarkDO::getChatId, chatId));
        return row != null ? row.getClearSequence() : null;
    }

    default int upsertMax(Long tenantId, Long chatId, Long userId, Long clearSequence) {
        long targetSeq = clearSequence != null ? clearSequence : 0L;
        ImChatClearWatermarkDO existing = selectOne(new LambdaQueryWrapperX<ImChatClearWatermarkDO>()
                .eq(ImChatClearWatermarkDO::getTenantId, tenantId)
                .eq(ImChatClearWatermarkDO::getUserId, userId)
                .eq(ImChatClearWatermarkDO::getChatId, chatId));
        LocalDateTime now = LocalDateTime.now();
        if (existing != null) {
            long currentSeq = existing.getClearSequence() != null ? existing.getClearSequence() : 0L;
            return update(null, new LambdaUpdateWrapper<ImChatClearWatermarkDO>()
                    .set(ImChatClearWatermarkDO::getClearSequence, Math.max(currentSeq, targetSeq))
                    .set(ImChatClearWatermarkDO::getClearedAt, now)
                    .eq(ImChatClearWatermarkDO::getId, existing.getId()));
        }
        ImChatClearWatermarkDO entity = new ImChatClearWatermarkDO();
        entity.setTenantId(tenantId);
        entity.setChatId(chatId);
        entity.setUserId(userId);
        entity.setClearSequence(targetSeq);
        entity.setClearedAt(now);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            ImChatClearWatermarkDO race = selectOne(new LambdaQueryWrapperX<ImChatClearWatermarkDO>()
                    .eq(ImChatClearWatermarkDO::getTenantId, tenantId)
                    .eq(ImChatClearWatermarkDO::getUserId, userId)
                    .eq(ImChatClearWatermarkDO::getChatId, chatId));
            if (race == null) {
                return 0;
            }
            long currentSeq = race.getClearSequence() != null ? race.getClearSequence() : 0L;
            return update(null, new LambdaUpdateWrapper<ImChatClearWatermarkDO>()
                    .set(ImChatClearWatermarkDO::getClearSequence, Math.max(currentSeq, targetSeq))
                    .set(ImChatClearWatermarkDO::getClearedAt, now)
                    .eq(ImChatClearWatermarkDO::getId, race.getId()));
        }
    }

}
