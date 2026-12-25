package com.shengyu.module.system.dal.mysql.im;

import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImUserCursorDO;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.springframework.dao.DataIntegrityViolationException;

import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Mapper
public interface ImUserCursorMapper extends BaseMapperX<ImUserCursorDO> {

    default int insertIgnore(Long tenantId, Long userId) {
        if (selectOne(new LambdaQueryWrapperX<ImUserCursorDO>()
                .select(ImUserCursorDO::getId)
                .eq(ImUserCursorDO::getTenantId, tenantId)
                .eq(ImUserCursorDO::getUserId, userId)) != null) {
            return 0;
        }
        ImUserCursorDO entity = new ImUserCursorDO();
        entity.setTenantId(tenantId);
        entity.setUserId(userId);
        entity.setNextCursorVersion(0L);
        entity.setDeleted(false);
        try {
            return insert(entity);
        } catch (DataIntegrityViolationException ignore) {
            return 0;
        }
    }

    @Select("SELECT id, tenant_id, user_id, next_cursor_version FROM im_user_cursor " +
            "WHERE tenant_id = #{tenantId} AND user_id = #{userId} AND deleted = 0 FOR UPDATE")
    ImUserCursorDO selectForUpdate(@Param("tenantId") Long tenantId, @Param("userId") Long userId);

    default int updateNext(Long tenantId, Long userId, Long nextCursorVersion) {
        return update(null, new LambdaUpdateWrapper<ImUserCursorDO>()
                .set(ImUserCursorDO::getNextCursorVersion, nextCursorVersion)
                .eq(ImUserCursorDO::getTenantId, tenantId)
                .eq(ImUserCursorDO::getUserId, userId));
    }

    default int insertIgnoreBatch(Long tenantId, List<Long> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return 0;
        }
        Set<Long> existingUserIds = selectListByUserIds(tenantId, userIds).stream()
                .map(ImUserCursorDO::getUserId)
                .collect(Collectors.toSet());
        int inserted = 0;
        for (Long uid : userIds) {
            if (uid == null || existingUserIds.contains(uid)) {
                continue;
            }
            inserted += insertIgnore(tenantId, uid);
            existingUserIds.add(uid);
        }
        return inserted;
    }

    default int incrementNextBatch(Long tenantId, List<Long> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return 0;
        }
        return update(null, new LambdaUpdateWrapper<ImUserCursorDO>()
                .setSql("next_cursor_version = next_cursor_version + 1")
                .eq(ImUserCursorDO::getTenantId, tenantId)
                .in(ImUserCursorDO::getUserId, userIds));
    }

    default List<ImUserCursorDO> selectListByUserIds(Long tenantId, List<Long> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<ImUserCursorDO>()
                .select(ImUserCursorDO::getId, ImUserCursorDO::getTenantId,
                        ImUserCursorDO::getUserId, ImUserCursorDO::getNextCursorVersion)
                .eq(ImUserCursorDO::getTenantId, tenantId)
                .in(ImUserCursorDO::getUserId, userIds));
    }

}
