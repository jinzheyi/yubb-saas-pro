package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchRecent;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface BpmLaunchRecentMapper extends BaseMapperX<BpmLaunchRecent> {

    default BpmLaunchRecent selectByUserAndProcess(Long userId, Long processId) {
        return selectOne(new LambdaQueryWrapper<BpmLaunchRecent>()
                .eq(BpmLaunchRecent::getUserId, userId)
                .eq(BpmLaunchRecent::getProcessId, processId)
                .last("LIMIT 1"));
    }

    default List<BpmLaunchRecent> selectListByUser(Long userId, int limit) {
        int safeLimit = limit > 0 ? limit : 12;
        return selectList(new LambdaQueryWrapper<BpmLaunchRecent>()
                .eq(BpmLaunchRecent::getUserId, userId)
                .orderByDesc(BpmLaunchRecent::getLastLaunchTime)
                .last("LIMIT " + safeLimit));
    }
}
