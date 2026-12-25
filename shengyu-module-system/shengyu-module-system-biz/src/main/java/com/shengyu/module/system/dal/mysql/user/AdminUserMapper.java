package com.shengyu.module.system.dal.mysql.user;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.collection.ArrayUtils;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.controller.admin.user.vo.user.UserPageReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Objects;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface AdminUserMapper extends BaseMapperX<AdminUserDO> {

    /**
     * 理论上SaaSUserId对应user表的多条记录，但这里会拼接上租户id，所以只会查询出一条记录
     * @param saasUserId SaaS用户表id
     * @return 结果
     */
    default AdminUserDO selectBySaasUserId(Long saasUserId) {
        return selectOne(AdminUserDO::getSaasUserId, saasUserId);
    }

    default AdminUserDO selectByTenantIdAndSaasUserId(Long tenantId, Long saasUserId) {
        return selectOne(new LambdaQueryWrapperX<AdminUserDO>()
                .eq(AdminUserDO::getTenantId, tenantId)
                .eq(AdminUserDO::getSaasUserId, saasUserId));
    }

    default AdminUserDO selectByOpenAccount(String openAccount) {
        return selectOne(AdminUserDO::getOpenAccount, openAccount);
    }

//    default PageResult<AdminUserDO> selectPage(UserPageReqVO reqVO, Collection<Long> deptIds) {
//        return selectPage(reqVO, new LambdaQueryWrapperX<AdminUserDO>()
//                .likeIfPresent(AdminUserDO::getUsername, reqVO.getUsername())
//                .likeIfPresent(AdminUserDO::getMobile, reqVO.getMobile())
//                .eqIfPresent(AdminUserDO::getStatus, reqVO.getStatus())
//                .betweenIfPresent(AdminUserDO::getCreateTime, reqVO.getCreateTime())
//                .inIfPresent(AdminUserDO::getDeptId, deptIds)
//                .orderByDesc(AdminUserDO::getId));
//    }

    /**
     * 跨数据源安全的用户分页查询：仅查租户库 system_users 单表，绝不跨库 JOIN 控制面 system_saas_user
     */
    default PageResult<AdminUserDO> selectPageForTenant(UserPageReqVO reqVO,
                                                        Collection<Long> userIds,
                                                        Collection<Long> matchedSaasUserIdsByUsername,
                                                        Collection<Long> matchedSaasUserIdsByMobile) {
        LocalDateTime startTime = ArrayUtils.get(reqVO.getCreateTime(), 0);
        LocalDateTime endTime = ArrayUtils.get(reqVO.getCreateTime(), 1);
        LambdaQueryWrapperX<AdminUserDO> wrapper = new LambdaQueryWrapperX<AdminUserDO>()
                .eqIfPresent(AdminUserDO::getStatus, reqVO.getStatus())
                .inIfPresent(AdminUserDO::getId, userIds)
                .inIfPresent(AdminUserDO::getSaasUserId, matchedSaasUserIdsByMobile);
        if (StrUtil.isNotBlank(reqVO.getUsername())) {
            wrapper.and(w -> {
                w.like(AdminUserDO::getNickname, reqVO.getUsername());
                if (CollUtil.isNotEmpty(matchedSaasUserIdsByUsername)) {
                    w.or().in(AdminUserDO::getSaasUserId, matchedSaasUserIdsByUsername);
                }
            });
        }
        if (startTime != null && endTime != null) {
            wrapper.between(AdminUserDO::getCreateTime, startTime, endTime);
        } else if (startTime != null) {
            wrapper.ge(AdminUserDO::getCreateTime, startTime);
        } else if (endTime != null) {
            wrapper.le(AdminUserDO::getCreateTime, endTime);
        }
        wrapper.orderByDesc(AdminUserDO::getCreateTime);
        return selectPage(reqVO, wrapper);
    }

    default List<AdminUserDO> selectListByNickname(String nickname) {
        return selectList(new LambdaQueryWrapperX<AdminUserDO>().like(AdminUserDO::getNickname, nickname));
    }

    default List<AdminUserDO> selectListByNicknameLikeLimit(String nickname, Integer limit) {
        int finalLimit = limit != null && limit > 0 ? Math.min(limit, 200) : 50;
        return selectList(new LambdaQueryWrapperX<AdminUserDO>()
                .likeIfPresent(AdminUserDO::getNickname, nickname)
                .last("LIMIT " + finalLimit));
    }

    default Long countByNicknameLike(String nickname, Long excludeUserId) {
        return selectCount(new LambdaQueryWrapperX<AdminUserDO>()
                .likeIfPresent(AdminUserDO::getNickname, nickname)
                .ne(excludeUserId != null, AdminUserDO::getId, excludeUserId));
    }

    default List<AdminUserDO> selectListByNicknameLikePage(String nickname, Long excludeUserId, Long offset, Integer limit) {
        long safeOffset = offset != null && offset > 0 ? offset : 0L;
        int finalLimit = limit != null && limit > 0 ? Math.min(limit, 200) : 20;
        return selectList(new LambdaQueryWrapperX<AdminUserDO>()
                .likeIfPresent(AdminUserDO::getNickname, nickname)
                .ne(excludeUserId != null, AdminUserDO::getId, excludeUserId)
                .last("LIMIT " + finalLimit + " OFFSET " + safeOffset));
    }

    default List<AdminUserDO> selectListByStatus(Integer status) {
        return selectList(AdminUserDO::getStatus, status);
    }

    default List<AdminUserDO> selectListByDeptIds(Collection<Long> deptIds) {
        return selectList(AdminUserDO::getDeptId, deptIds);
    }

}
