package com.shengyu.module.platform.dal.mysql.datasource;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * 平台租户数据源池 Mapper（强制走控制面 master 主库）
 *
 * @author 圣钰科技
 */
@Mapper
@MasterDS
public interface TenantDataSourceMapper extends BaseMapperX<TenantDataSourceDO> {

    default TenantDataSourceDO selectByDsKey(String dsKey) {
        return selectOne(TenantDataSourceDO::getDsKey, dsKey);
    }

    default List<TenantDataSourceDO> selectListByCondition(Long tenantId, String name, String dbType, Integer status) {
        return selectList(new LambdaQueryWrapperX<TenantDataSourceDO>()
                .eqIfPresent(TenantDataSourceDO::getTenantId, tenantId)
                .likeIfPresent(TenantDataSourceDO::getName, name)
                .eqIfPresent(TenantDataSourceDO::getDbType, dbType)
                .eqIfPresent(TenantDataSourceDO::getStatus, status)
                .orderByDesc(TenantDataSourceDO::getId));
    }

}
