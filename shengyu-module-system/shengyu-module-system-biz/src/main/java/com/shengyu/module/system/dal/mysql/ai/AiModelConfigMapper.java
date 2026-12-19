package com.shengyu.module.system.dal.mysql.ai;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * AI 模型配置 Mapper
 */
@Mapper
public interface AiModelConfigMapper extends BaseMapperX<AiModelConfigDO> {
}
