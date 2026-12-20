package com.shengyu.module.platform.dal.mysql.area;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.dal.dataobject.area.PlatformAreaDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * 地区 Mapper（平台统一维护）
 *
 * @author 圣钰科技
 */
@Mapper
public interface PlatformAreaMapper extends BaseMapperX<PlatformAreaDO> {

    default PlatformAreaDO selectByNameAndParentId(String name, Integer parentId) {
        return selectOne(new LambdaQueryWrapperX<PlatformAreaDO>()
                .eq(PlatformAreaDO::getName, name)
                .eq(PlatformAreaDO::getParentId, parentId));
    }

    default Long selectCountByParentId(Integer parentId) {
        return selectCount(PlatformAreaDO::getParentId, parentId);
    }

    /**
     * 获得维护新增号段的下一个可用 id（90000000+，避开行政区划编码）
     */
    default Integer selectNextGeneratedId() {
        PlatformAreaDO max = selectOne(new LambdaQueryWrapperX<PlatformAreaDO>()
                .ge(PlatformAreaDO::getId, GENERATED_ID_BASE)
                .orderByDesc(PlatformAreaDO::getId)
                .last("LIMIT 1"));
        return max != null ? max.getId() + 1 : GENERATED_ID_BASE;
    }

    int GENERATED_ID_BASE = 90000000;

}
