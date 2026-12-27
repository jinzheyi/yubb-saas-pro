package com.shengyu.module.system.dal.mysql.im;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImChatDO;
import com.shengyu.module.system.enums.im.ImConversationTypeEnum;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.springframework.dao.DataIntegrityViolationException;

import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;

@Mapper
public interface ImChatMapper extends BaseMapperX<ImChatDO> {

    default ImChatDO selectSingleChat(Long user1, Long user2, Integer chatType) {
        return selectOne(new LambdaQueryWrapperX<ImChatDO>()
                .eq(ImChatDO::getChatType, chatType)
                .eq(ImChatDO::getSingleUser1, user1)
                .eq(ImChatDO::getSingleUser2, user2)
                .eq(ImChatDO::getDeleted, false));
    }

    default ImChatDO selectGroupChat(Long groupId, Integer chatType) {
        return selectOne(new LambdaQueryWrapperX<ImChatDO>()
                .eq(ImChatDO::getChatType, chatType)
                .eq(ImChatDO::getGroupId, groupId)
                .eq(ImChatDO::getDeleted, false));
    }

    default ImChatDO selectServiceAccountChat(Long userId, String serviceCode) {
        return selectOne(new LambdaQueryWrapperX<ImChatDO>()
                .eq(ImChatDO::getChatType, ImConversationTypeEnum.SERVICE_ACCOUNT.getType())
                .eq(ImChatDO::getServiceCode, serviceCode)
                .eq(ImChatDO::getSingleUser1, userId)
                .eq(ImChatDO::getDeleted, false));
    }

    default int insertServiceAccountChatIfAbsent(Long tenantId, Long chatId, Long userId, String serviceCode, Integer status) {
        if (selectServiceAccountChat(userId, serviceCode) != null) {
            return 0;
        }
        ImChatDO entity = new ImChatDO();
        entity.setId(chatId);
        entity.setTenantId(tenantId);
        entity.setChatType(ImConversationTypeEnum.SERVICE_ACCOUNT.getType());
        entity.setServiceCode(serviceCode);
        entity.setSingleUser1(userId);
        entity.setSingleUser2(100001L);
        entity.setStatus(status);
        entity.setLastSequence(0L);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    default int insertGroupChatIfAbsent(Long tenantId, Long chatId, Integer chatType, Long groupId, Integer status) {
        if (selectGroupChat(groupId, chatType) != null) {
            return 0;
        }
        ImChatDO entity = new ImChatDO();
        entity.setId(chatId);
        entity.setTenantId(tenantId);
        entity.setChatType(chatType);
        entity.setGroupId(groupId);
        entity.setStatus(status);
        entity.setLastSequence(0L);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    default int insertSingleChatIfAbsent(Long tenantId, Long chatId, Integer chatType, Long user1, Long user2, Integer status) {
        if (selectSingleChat(user1, user2, chatType) != null) {
            return 0;
        }
        ImChatDO entity = new ImChatDO();
        entity.setId(chatId);
        entity.setTenantId(tenantId);
        entity.setChatType(chatType);
        entity.setSingleUser1(user1);
        entity.setSingleUser2(user2);
        entity.setStatus(status);
        entity.setLastSequence(0L);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    @Select("SELECT last_sequence FROM im_chat WHERE id = #{chatId} FOR UPDATE")
    Long selectLastSequenceForUpdate(@Param("chatId") Long chatId);

    default int syncLastSequenceIfHigher(Long chatId, Long sequence) {
        if (chatId == null || sequence == null) {
            return 0;
        }
        return update(null, new LambdaUpdateWrapper<ImChatDO>()
                .set(ImChatDO::getLastSequence, sequence)
                .eq(ImChatDO::getId, chatId)
                .lt(ImChatDO::getLastSequence, sequence));
    }

    default List<Long> selectSingleChatPeerUserIds(Long userId) {
        List<ImChatDO> chats = selectList(new LambdaQueryWrapperX<ImChatDO>()
                .select(ImChatDO::getSingleUser1, ImChatDO::getSingleUser2)
                .eq(ImChatDO::getChatType, ImConversationTypeEnum.SINGLE.getType())
                .and(w -> w.eq(ImChatDO::getSingleUser1, userId).or().eq(ImChatDO::getSingleUser2, userId)));
        return chats.stream()
                .map(c -> Objects.equals(c.getSingleUser1(), userId) ? c.getSingleUser2() : c.getSingleUser1())
                .filter(Objects::nonNull)
                .distinct()
                .collect(Collectors.toList());
    }

    /**
     * 跨数据库原子递增会话序号（MySQL 8 / PostgreSQL / 达梦 DM8 均支持行锁 FOR UPDATE）
     */
    default Long nextSequence(Long chatId) {
        Long current = selectLastSequenceForUpdate(chatId);
        long next = (current != null ? current : 0L) + 1L;
        update(null, new LambdaUpdateWrapper<ImChatDO>()
                .set(ImChatDO::getLastSequence, next)
                .eq(ImChatDO::getId, chatId));
        return next;
    }

}
