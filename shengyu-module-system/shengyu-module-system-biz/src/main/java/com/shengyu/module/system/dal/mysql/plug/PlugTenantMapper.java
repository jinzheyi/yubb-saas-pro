package com.shengyu.module.system.dal.mysql.plug;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.controller.admin.plug.vo.tenant.PlugTenantPageReqVO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import org.apache.ibatis.annotations.Mapper;

/**
 * 租户应用 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
@MasterDS
public interface PlugTenantMapper extends BaseMapperX<PlugTenantDO> {

    default PageResult<PlugTenantDO> selectPage(PlugTenantPageReqVO reqVO) {
        return selectPage(reqVO, new LambdaQueryWrapperX<PlugTenantDO>()
                .eqIfPresent(PlugTenantDO::getStatus, reqVO.getStatus())
                .eqIfPresent(PlugTenantDO::getEnable, reqVO.getEnable())
                .eqIfPresent(PlugTenantDO::getSubStatus, reqVO.getSubStatus())
                .betweenIfPresent(PlugTenantDO::getCreateTime, reqVO.getCreateTime())
                .orderByDesc(PlugTenantDO::getCreateTime));
    }

    /**
     * 查询当前租户自己已上架、平台正常启用且订阅有效的拥有的插件（菜单合成口径）
     *
     * 订阅有效 = sub_status ∈ {有效, 即将到期} 且未过 expire_time
     * @return 当前租户自己已上架且平台正常启用、订阅有效的拥有的插件
     */
    default List<PlugTenantDO> selectListStatusAndEnable() {
        return selectList(new LambdaQueryWrapper<PlugTenantDO>()
            .eq(PlugTenantDO::getStatus, CommonStatusEnum.ENABLE.getStatus())
            .eq(PlugTenantDO::getEnable, CommonStatusEnum.ENABLE.getStatus())
            .in(PlugTenantDO::getSubStatus, Arrays.asList(
                PlugSubscribeStatusEnum.ACTIVE.getStatus(), PlugSubscribeStatusEnum.EXPIRING.getStatus()))
            .and(w -> w.isNull(PlugTenantDO::getExpireTime)
                .or().gt(PlugTenantDO::getExpireTime, LocalDateTime.now())));
    }

    /**
     * 查询订阅有效但已到期的插件授权（供到期 Job 使用）
     *
     * 实时校验以 expire_time 为准（Job 未跑的窗口内防线依然拦截），本查询为数据层显式兜底
     *
     * @param now 当前时间
     * @return 订阅有效（有效/即将到期）的到期授权列表
     */
    default List<PlugTenantDO> selectListEnabledExpired(LocalDateTime now) {
        return selectList(new LambdaQueryWrapper<PlugTenantDO>()
            .in(PlugTenantDO::getSubStatus, Arrays.asList(
                PlugSubscribeStatusEnum.ACTIVE.getStatus(), PlugSubscribeStatusEnum.EXPIRING.getStatus()))
            .isNotNull(PlugTenantDO::getExpireTime)
            .lt(PlugTenantDO::getExpireTime, now));
    }

    /**
     * 查询当前租户即将到期且仍处于「有效」状态的插件授权（供到期提醒 Job 使用）
     *
     * 只扫 ACTIVE，避免 EXPIRING 记录被重复提醒
     *
     * @param now 当前时间
     * @param deadlineTime 截止时间节点
     * @return 即将到期且仍启用的授权列表
     */
    default List<PlugTenantDO> selectListEnabledExpiringBetween(LocalDateTime now, LocalDateTime deadlineTime) {
        return selectList(new LambdaQueryWrapper<PlugTenantDO>()
            .eq(PlugTenantDO::getSubStatus, PlugSubscribeStatusEnum.ACTIVE.getStatus())
            .isNotNull(PlugTenantDO::getExpireTime)
            .between(PlugTenantDO::getExpireTime, now, deadlineTime));
    }

    /**
     * 查询当前租户自己拥有的插件
     * @return 当前租户自己拥有的插件
     */
    default List<PlugTenantDO> selectListAll() {
        return selectList();
    }

}
