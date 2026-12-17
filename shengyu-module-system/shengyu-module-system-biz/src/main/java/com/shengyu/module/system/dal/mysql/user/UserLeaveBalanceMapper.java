package com.shengyu.module.system.dal.mysql.user;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.system.dal.dataobject.user.UserLeaveBalanceDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface UserLeaveBalanceMapper extends BaseMapperX<UserLeaveBalanceDO> {

    default UserLeaveBalanceDO selectOneByUserYearType(Long userId, Integer year, String leaveType) {
        return selectOne(new LambdaQueryWrapper<UserLeaveBalanceDO>()
                .eq(UserLeaveBalanceDO::getUserId, userId)
                .eq(UserLeaveBalanceDO::getLeaveYear, year)
                .eq(UserLeaveBalanceDO::getLeaveType, leaveType)
                .last("LIMIT 1"));
    }

    default List<UserLeaveBalanceDO> selectListByUserYear(Long userId, Integer year) {
        return selectList(new LambdaQueryWrapper<UserLeaveBalanceDO>()
                .eq(UserLeaveBalanceDO::getUserId, userId)
                .eq(UserLeaveBalanceDO::getLeaveYear, year)
                .orderByAsc(UserLeaveBalanceDO::getId));
    }
}
