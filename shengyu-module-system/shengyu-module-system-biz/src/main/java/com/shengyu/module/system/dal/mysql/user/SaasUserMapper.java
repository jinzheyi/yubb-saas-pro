package com.shengyu.module.system.dal.mysql.user;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * @author 圣钰科技
 * @description: 所属SaaS用户持久层（控制面全局表，强制走 master 主库）
 * @date 2024/3/17 23:02
 */
@Mapper
@MasterDS
public interface SaasUserMapper extends BaseMapperX<SaasUserDO> {

    default SaasUserDO selectByUsername(String username) {
        return selectOne(SaasUserDO::getUsername, username);
    }

    default SaasUserDO selectByMobile(String mobile) {
        return selectOne(SaasUserDO::getMobile, mobile);
    }

    default List<SaasUserDO> selectListByUsernameLike(String username) {
        return selectList(new LambdaQueryWrapperX<SaasUserDO>()
                .like(SaasUserDO::getUsername, username));
    }

    default List<SaasUserDO> selectListByMobileLike(String mobile) {
        return selectList(new LambdaQueryWrapperX<SaasUserDO>()
                .like(SaasUserDO::getMobile, mobile));
    }

}
