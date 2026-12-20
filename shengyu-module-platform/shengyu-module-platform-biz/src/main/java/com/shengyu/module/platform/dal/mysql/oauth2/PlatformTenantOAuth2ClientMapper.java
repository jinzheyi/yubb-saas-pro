package com.shengyu.module.platform.dal.mysql.oauth2;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformTenantOAuth2ClientDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * 租户级 OAuth2 客户端覆盖配置 Mapper
 *
 * 表为全局表（前缀 tenant 在 ignore-tables-prefix），租户条件由查询显式携带。
 *
 * @author 圣钰科技
 */
@Mapper
public interface PlatformTenantOAuth2ClientMapper extends BaseMapperX<PlatformTenantOAuth2ClientDO> {

    default PlatformTenantOAuth2ClientDO selectByTenantIdAndClientId(Long tenantId, String clientId) {
        return selectOne(new LambdaQueryWrapperX<PlatformTenantOAuth2ClientDO>()
                .eq(PlatformTenantOAuth2ClientDO::getTenantId, tenantId)
                .eq(PlatformTenantOAuth2ClientDO::getClientId, clientId));
    }

    default List<PlatformTenantOAuth2ClientDO> selectListByTenantId(Long tenantId) {
        return selectList(new LambdaQueryWrapperX<PlatformTenantOAuth2ClientDO>()
                .eq(PlatformTenantOAuth2ClientDO::getTenantId, tenantId));
    }

    default int deleteByTenantId(Long tenantId) {
        return delete(new LambdaQueryWrapperX<PlatformTenantOAuth2ClientDO>()
                .eq(PlatformTenantOAuth2ClientDO::getTenantId, tenantId));
    }

}
