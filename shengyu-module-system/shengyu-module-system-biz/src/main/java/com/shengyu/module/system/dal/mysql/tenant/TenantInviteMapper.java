package com.shengyu.module.system.dal.mysql.tenant;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.module.system.dal.dataobject.tenant.TenantInviteDO;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
@MasterDS
public interface TenantInviteMapper extends BaseMapperX<TenantInviteDO> {
    default TenantInviteDO selectByCode(String code) { return selectOne(TenantInviteDO::getInviteCode, code); }

    /**
     * 原子递增邀请码已使用次数，避免高并发突破 max_use_count 限制
     */
    @Update("UPDATE system_tenant_invite SET used_count = used_count + 1 " +
            "WHERE id = #{id} AND status = 0 AND deleted = 0 " +
            "AND (max_use_count = 0 OR used_count < max_use_count)")
    int incrementUsedCountIfAvailable(@Param("id") Long id);

    /**
     * 补偿递减邀请码已使用次数（当跨库创建成员或写申请失败时回滚配额）
     */
    @Update("UPDATE system_tenant_invite SET used_count = used_count - 1 " +
            "WHERE id = #{id} AND used_count > 0 AND deleted = 0")
    int decrementUsedCountIfPositive(@Param("id") Long id);
}
