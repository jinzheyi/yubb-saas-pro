package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchFavorite;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

import java.util.List;

@Mapper
public interface BpmLaunchFavoriteMapper extends BaseMapperX<BpmLaunchFavorite> {

    default BpmLaunchFavorite selectByUserAndProcess(Long userId, Long processId) {
        return selectOne(new LambdaQueryWrapper<BpmLaunchFavorite>()
                .eq(BpmLaunchFavorite::getUserId, userId)
                .eq(BpmLaunchFavorite::getProcessId, processId)
                .last("LIMIT 1"));
    }

    default List<BpmLaunchFavorite> selectListByUser(Long userId) {
        return selectList(new LambdaQueryWrapper<BpmLaunchFavorite>()
                .eq(BpmLaunchFavorite::getUserId, userId)
                .orderByDesc(BpmLaunchFavorite::getCreateTime));
    }

    @Update("UPDATE sy_bpm_launch_favorite SET deleted = 0, update_time = NOW() WHERE user_id = #{userId} AND process_id = #{processId} AND deleted = 1")
    int restoreDeleted(@Param("userId") Long userId, @Param("processId") Long processId);
}
