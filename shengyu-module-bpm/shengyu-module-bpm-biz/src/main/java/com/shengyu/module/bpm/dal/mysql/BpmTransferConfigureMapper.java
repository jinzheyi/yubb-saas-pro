package com.shengyu.module.bpm.dal.mysql;

import org.apache.ibatis.annotations.Mapper;

import com.github.yulichang.base.MPJBaseMapper;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import java.util.Date;
import java.util.List;

/**
 * <p>
 * 流程转办配置 Mapper 接口
 * </p>
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Mapper
public interface BpmTransferConfigureMapper extends MPJBaseMapper<BpmTransferConfigure> {

    default BpmTransferConfigure selectBpmTransferConfigureByUserId(String userId, Date nowTime, Integer enable) {
        MPJLambdaWrapper<BpmTransferConfigure> wrapper = new MPJLambdaWrapper<BpmTransferConfigure>()
            .eq(BpmTransferConfigure::getUserId, userId)
            .le(BpmTransferConfigure::getBeginTime, nowTime)
            .ge(BpmTransferConfigure::getEndTime, nowTime);
        
        // 如果传入了 enable 参数，则增加启用状态过滤
        if (enable != null) {
            wrapper.eq(BpmTransferConfigure::getEnable, enable);
        }
        
        // 使用 selectList 取第一条
        List<BpmTransferConfigure> list = selectList(wrapper);
        return list.isEmpty() ? null : list.get(0);
    }

}
