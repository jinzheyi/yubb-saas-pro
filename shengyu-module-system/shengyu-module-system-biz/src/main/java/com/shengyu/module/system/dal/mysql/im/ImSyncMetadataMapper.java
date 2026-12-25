package com.shengyu.module.system.dal.mysql.im;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.im.ImSyncMetadataDO;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface ImSyncMetadataMapper extends BaseMapperX<ImSyncMetadataDO> {

    default ImSyncMetadataDO selectByTenantId(Long tenantId) {
        return selectOne(new LambdaQueryWrapperX<ImSyncMetadataDO>()
                .eq(ImSyncMetadataDO::getTenantId, tenantId));
    }

}
