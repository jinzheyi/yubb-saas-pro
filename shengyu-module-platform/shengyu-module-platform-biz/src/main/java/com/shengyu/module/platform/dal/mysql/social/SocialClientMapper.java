package com.shengyu.module.platform.dal.mysql.social;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.controller.platform.socail.vo.client.SocialClientPageReqVO;
import com.shengyu.module.platform.dal.dataobject.social.SocialClientDO;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface SocialClientMapper extends BaseMapperX<SocialClientDO> {

    default SocialClientDO selectBySocialTypeAndUserType(Integer socialType, Integer userType) {
        return selectByTenantIdAndSocialTypeAndUserType(0L, socialType, userType);
    }

    default SocialClientDO selectByTenantIdAndSocialTypeAndUserType(Long tenantId, Integer socialType, Integer userType) {
        return selectOne(new LambdaQueryWrapperX<SocialClientDO>()
                .eq(SocialClientDO::getTenantId, tenantId == null ? 0L : tenantId)
                .eq(SocialClientDO::getSocialType, socialType)
                .eq(SocialClientDO::getUserType, userType)
                .orderByAsc(SocialClientDO::getStatus)
                .orderByDesc(SocialClientDO::getId)
                .last("LIMIT 1"));
    }

    default java.util.List<SocialClientDO> selectListByTenantId(Long tenantId) {
        return selectList(new LambdaQueryWrapperX<SocialClientDO>()
                .eq(SocialClientDO::getTenantId, tenantId)
                .orderByAsc(SocialClientDO::getSocialType));
    }

    default PageResult<SocialClientDO> selectPage(SocialClientPageReqVO reqVO) {
        return selectPage(reqVO, new LambdaQueryWrapperX<SocialClientDO>()
                .eq(SocialClientDO::getTenantId, 0L)
                .likeIfPresent(SocialClientDO::getName, reqVO.getName())
                .eqIfPresent(SocialClientDO::getSocialType, reqVO.getSocialType())
                .eqIfPresent(SocialClientDO::getUserType, reqVO.getUserType())
                .eqIfPresent(SocialClientDO::getClientId, reqVO.getClientId())
                .eqIfPresent(SocialClientDO::getStatus, reqVO.getStatus())
                .orderByDesc(SocialClientDO::getCreateTime));
    }

}
