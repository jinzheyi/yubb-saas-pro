package com.shengyu.module.system.job.plug;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.quartz.core.handler.JobHandler;
import com.shengyu.framework.tenant.core.aop.TenantIgnore;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.dal.mysql.plug.PlugTenantMapper;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 插件订阅到期 Job
 *
 * 每日扫描订阅有效（ACTIVE / EXPIRING）但已到期的插件授权（expire_time < now），
 * 将 sub_status 置为 EXPIRED，驱动订阅状态机。
 *
 * 说明：菜单合成（getMentIdList）与接口校验（hasAllPlugApp）本身已带实时过期过滤，
 * 本 Job 是数据层的显式兜底，保证授权列表、报表与续订运营口径一致。
 *
 * 历史 bug 修复：旧版本把 enable 置 0（0 = 启用，语义反置），本版本改由 sub_status 表达到期，
 * enable 回归纯粹的「平台广播停用」开关语义。
 *
 * 建议 cron 表达式: 0 30 2 * * ?（每天凌晨 2:30 执行）
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class PlugExpireJob implements JobHandler {

    @Resource
    private PlugTenantMapper plugTenantMapper;

    @Resource
    private com.shengyu.module.system.framework.plug.PlugAuthorizationLocalCache plugAuthorizationLocalCache;

    @Override
    @TenantIgnore
    public String execute(String param) {
        LocalDateTime now = LocalDateTime.now();

        // 1. 查询订阅有效但已到期的授权记录（@TenantIgnore 跨租户扫描）
        List<PlugTenantDO> expiredList = plugTenantMapper.selectListEnabledExpired(now);
        if (CollUtil.isEmpty(expiredList)) {
            return "插件订阅到期检查完成：无到期授权";
        }

        // 2. 批量置为已到期（驱动订阅状态机，enable 不再承载到期语义）
        List<PlugTenantDO> updates = expiredList.stream().map(pt -> {
            PlugTenantDO update = new PlugTenantDO();
            update.setId(pt.getId());
            update.setSubStatus(PlugSubscribeStatusEnum.EXPIRED.getStatus());
            return update;
        }).collect(Collectors.toList());
        plugTenantMapper.updateBatch(updates);
        // 授权快照全量失效（到期立即生效）
        plugAuthorizationLocalCache.invalidateAll();

        long tenantCount = expiredList.stream().map(PlugTenantDO::getTenantId).distinct().count();
        String result = String.format("插件订阅到期处理完成：涉及租户 %d 个，置为已到期 %d 条",
                tenantCount, updates.size());
        log.info("[execute]{}", result);
        return result;
    }

}
