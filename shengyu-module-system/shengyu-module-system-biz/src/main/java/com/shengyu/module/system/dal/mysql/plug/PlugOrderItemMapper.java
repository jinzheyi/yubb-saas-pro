package com.shengyu.module.system.dal.mysql.plug;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.system.dal.dataobject.plug.PlugOrderItemDO;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import org.apache.ibatis.annotations.Mapper;

/**
 * 订单项 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
@MasterDS
public interface PlugOrderItemMapper extends BaseMapperX<PlugOrderItemDO> {

}
