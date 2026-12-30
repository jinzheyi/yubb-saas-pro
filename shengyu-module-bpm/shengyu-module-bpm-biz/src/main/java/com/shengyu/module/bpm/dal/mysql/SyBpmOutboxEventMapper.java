package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.shengyu.module.bpm.dal.dataobject.SyBpmOutboxEventDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * SyBpm 事务性 Outbox 事件 Mapper。
 *
 * @author 圣钰科技
 */
@Mapper
public interface SyBpmOutboxEventMapper extends BaseMapper<SyBpmOutboxEventDO> {
}
