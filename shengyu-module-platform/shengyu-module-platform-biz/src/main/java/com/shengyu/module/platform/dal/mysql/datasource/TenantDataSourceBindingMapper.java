package com.shengyu.module.platform.dal.mysql.datasource;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * 租户与数据源路由绑定 Mapper（强制走控制面 master 主库）
 *
 * @author 圣钰科技
 */
@Mapper
@MasterDS
public interface TenantDataSourceBindingMapper extends BaseMapperX<TenantDataSourceBindingDO> {

    default TenantDataSourceBindingDO selectByTenantId(Long tenantId) {
        return selectOne(TenantDataSourceBindingDO::getTenantId, tenantId);
    }

    default long selectCountByPrimaryDsKey(String dsKey) {
        return selectCount(TenantDataSourceBindingDO::getPrimaryDsKey, dsKey);
    }

    default List<TenantDataSourceBindingDO> selectListByPrimaryDsKey(String dsKey) {
        return selectList(TenantDataSourceBindingDO::getPrimaryDsKey, dsKey);
    }

}
