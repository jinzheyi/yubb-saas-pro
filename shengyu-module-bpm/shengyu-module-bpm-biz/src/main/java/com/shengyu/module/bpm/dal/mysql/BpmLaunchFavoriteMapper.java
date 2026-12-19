package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchFavorite;
import org.apache.ibatis.annotations.Mapper;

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
}
