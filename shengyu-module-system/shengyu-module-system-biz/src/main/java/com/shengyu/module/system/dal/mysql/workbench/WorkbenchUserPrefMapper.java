package com.shengyu.module.system.dal.mysql.workbench;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.workbench.WorkbenchUserPrefDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * 员工工作台个性化配置 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
public interface WorkbenchUserPrefMapper extends BaseMapperX<WorkbenchUserPrefDO> {

    default WorkbenchUserPrefDO selectByUserId(Long userId) {
        return selectOne(new LambdaQueryWrapperX<WorkbenchUserPrefDO>()
                .eq(WorkbenchUserPrefDO::getUserId, userId));
    }

}
