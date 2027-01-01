package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.shengyu.module.bpm.dal.dataobject.SyBpmExecutionTokenDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * SyBpm DAG 执行令牌 Mapper。
 *
 * @author 圣钰科技
 */
@Mapper
public interface SyBpmExecutionTokenMapper extends BaseMapper<SyBpmExecutionTokenDO> {
}
