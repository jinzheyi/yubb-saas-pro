package com.shengyu.module.platform.dal.mysql.sensitiveword;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordPageReqVO;
import com.shengyu.module.platform.dal.dataobject.sensitiveword.PlatformSensitiveWordDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * 敏感词 Mapper（平台侧，仅操作 tenant_id = 0 的平台主数据行）
 *
 * 注意：平台请求无租户上下文，租户拦截器不会自动拼接 tenant_id，
 * 所有查询必须显式过滤 tenant_id = 0，避免读到租户侧数据。
 */
@Mapper
public interface PlatformSensitiveWordMapper extends BaseMapperX<PlatformSensitiveWordDO> {

    /**
     * 平台主数据租户 ID
     */
    Long PLATFORM_TENANT_ID = 0L;

    default PageResult<PlatformSensitiveWordDO> selectPage(SensitiveWordPageReqVO reqVO) {
        LambdaQueryWrapperX<PlatformSensitiveWordDO> wrapper = new LambdaQueryWrapperX<PlatformSensitiveWordDO>()
                .eq(PlatformSensitiveWordDO::getTenantId, PLATFORM_TENANT_ID)
                .likeIfPresent(PlatformSensitiveWordDO::getName, reqVO.getName())
                .eqIfPresent(PlatformSensitiveWordDO::getStatus, reqVO.getStatus())
                .betweenIfPresent(PlatformSensitiveWordDO::getCreateTime, reqVO.getCreateTime())
                .orderByDesc(PlatformSensitiveWordDO::getId);
        // tags 是 JSON 数组列，按标签精确匹配
        if (reqVO.getTag() != null && !reqVO.getTag().isEmpty()) {
            wrapper.apply("JSON_CONTAINS(tags, JSON_QUOTE({0}))", reqVO.getTag());
        }
        return selectPage(reqVO, wrapper);
    }

    default List<PlatformSensitiveWordDO> selectListByStatus(Integer status) {
        return selectList(new LambdaQueryWrapperX<PlatformSensitiveWordDO>()
                .eq(PlatformSensitiveWordDO::getTenantId, PLATFORM_TENANT_ID)
                .eqIfPresent(PlatformSensitiveWordDO::getStatus, status));
    }

    default PlatformSensitiveWordDO selectByName(String name) {
        return selectOne(PlatformSensitiveWordDO::getTenantId, PLATFORM_TENANT_ID,
                PlatformSensitiveWordDO::getName, name);
    }

}
