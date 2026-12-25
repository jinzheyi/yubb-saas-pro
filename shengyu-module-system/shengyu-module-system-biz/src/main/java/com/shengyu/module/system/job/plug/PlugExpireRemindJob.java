package com.shengyu.module.system.job.plug;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.quartz.core.handler.JobHandler;
import com.shengyu.framework.tenant.core.aop.TenantIgnore;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.api.plug.PlugAppApi;
import com.shengyu.module.platform.api.plug.dto.PlugAppSimpleRespDTO;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.controller.admin.notify.vo.template.NotifyTemplateSaveReqVO;
import com.shengyu.module.system.dal.dataobject.notify.NotifyTemplateDO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.dal.mysql.plug.PlugTenantMapper;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import com.shengyu.module.system.framework.plug.PlugAuthorizationLocalCache;
import com.shengyu.module.system.service.notify.NotifySendService;
import com.shengyu.module.system.service.notify.NotifyTemplateService;
import com.shengyu.module.system.service.tenant.TenantService;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.stream.Collectors;

/**
 * 插件订阅到期提醒 Job
 *
 * 每日扫描「有效」且 7 天内到期的插件授权：
 *   1. 将订阅状态 ACTIVE → EXPIRING（驱动订阅状态机，供前端高亮与运营口径使用）；
 *   2. 按租户给租户联系人（contactUserId）发送站内信提醒。
 *
 * 站内信模板按租户兜底自建（system_notify_template 为租户隔离数据，
 * 平台侧模板租户不可见，首次发送时在租户上下文内自动补建）。
 *
 * 建议 cron 表达式: 0 0 3 * * ?（每天凌晨 3:00 执行）
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class PlugExpireRemindJob implements JobHandler {

    /**
     * 到期提醒站内信模板编码
     */
    public static final String REMIND_TEMPLATE_CODE = "plug_expire_remind";

    /**
     * 提前提醒天数
     */
    private static final int REMIND_AHEAD_DAYS = 7;

    private static final DateTimeFormatter DATE_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd");

    @Resource
    private PlugTenantMapper plugTenantMapper;

    @Resource
    private PlugAuthorizationLocalCache plugAuthorizationLocalCache;

    @Resource
    private PlugAppApi plugAppApi;

    @Resource
    private TenantService tenantService;

    @Resource
    private NotifyTemplateService notifyTemplateService;

    @Resource
    private NotifySendService notifySendService;

    @Override
    @TenantIgnore
    public String execute(String param) {
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime deadline = now.plusDays(REMIND_AHEAD_DAYS);

        // 1. 扫描订阅「有效」且 7 天内到期的授权（@TenantIgnore 跨租户扫描）
        List<PlugTenantDO> expiringList = plugTenantMapper.selectListEnabledExpiringBetween(now, deadline);
        if (CollUtil.isEmpty(expiringList)) {
            return "插件订阅到期提醒完成：无即将到期授权";
        }

        // 2. 按租户分组发送站内信（发送失败不阻断状态机流转）
        Map<Long, List<PlugTenantDO>> tenantGroup = expiringList.stream()
                .collect(Collectors.groupingBy(PlugTenantDO::getTenantId));
        int notifyCount = 0;
        for (Map.Entry<Long, List<PlugTenantDO>> entry : tenantGroup.entrySet()) {
            Long tenantId = entry.getKey();
            List<PlugTenantDO> tenantExpiring = entry.getValue();
            try {
                notifyCount += sendRemindNotify(tenantId, tenantExpiring);
            } catch (Exception e) {
                log.error("[sendRemindNotify][租户({}) 到期提醒站内信发送失败，不影响状态流转]", tenantId, e);
            }
        }

        // 3. 驱动订阅状态机：ACTIVE → EXPIRING
        List<PlugTenantDO> updates = expiringList.stream().map(pt -> {
            PlugTenantDO update = new PlugTenantDO();
            update.setId(pt.getId());
            update.setSubStatus(PlugSubscribeStatusEnum.EXPIRING.getStatus());
            return update;
        }).collect(Collectors.toList());
        plugTenantMapper.updateBatch(updates);
        // 授权快照全量失效
        plugAuthorizationLocalCache.invalidateAll();

        String result = String.format("插件订阅到期提醒完成：涉及租户 %d 个，授权 %d 条进入即将到期状态，发送站内信 %d 封",
                tenantGroup.size(), updates.size(), notifyCount);
        log.info("[execute]{}", result);
        return result;
    }

    /**
     * 给租户联系人发送到期提醒站内信
     *
     * @return 实际发送条数
     */
    private int sendRemindNotify(Long tenantId, List<PlugTenantDO> tenantExpiring) {
        TenantRespDTO tenant = tenantService.getTenantById(tenantId);
        if (Objects.isNull(tenant) || Objects.isNull(tenant.getContactUserId())) {
            log.warn("[sendRemindNotify][租户({}) 不存在或未配置联系人，跳过站内信提醒]", tenantId);
            return 0;
        }
        // 组装模板参数：插件名 + 最早到期时间
        List<Long> appIds = tenantExpiring.stream().map(PlugTenantDO::getPlugAppId).collect(Collectors.toList());
        String appNames = plugAppApi.getPlugAppList(appIds, null).stream()
                .map(PlugAppSimpleRespDTO::getName).collect(Collectors.joining("、"));
        LocalDateTime earliestExpire = tenantExpiring.stream()
                .map(PlugTenantDO::getExpireTime).filter(Objects::nonNull)
                .min(LocalDateTime::compareTo).orElse(null);
        if (StringUtils.isBlank(appNames) || Objects.isNull(earliestExpire)) {
            return 0;
        }
        Map<String, Object> templateParams = new HashMap<>(4);
        templateParams.put("appNames", appNames);
        templateParams.put("expireTime", DATE_FORMATTER.format(earliestExpire));
        // 站内信必须写入租户上下文（消息归属租户、模板按租户隔离）
        return TenantUtils.execute(tenantId, () -> {
            // 模板兜底自建：平台侧模板对租户不可见，首次发送时在租户内补建一份
            ensureTenantTemplate();
            Long messageId = notifySendService.sendSingleNotifyToAdmin(
                    tenant.getContactUserId(), REMIND_TEMPLATE_CODE, templateParams);
            return Objects.nonNull(messageId) ? 1 : 0;
        });
    }

    /**
     * 确保当前租户存在到期提醒站内信模板，不存在则按平台默认文案自建
     */
    private void ensureTenantTemplate() {
        NotifyTemplateDO template = notifyTemplateService.getNotifyTemplateByCodeFromCache(REMIND_TEMPLATE_CODE);
        if (Objects.nonNull(template)) {
            return;
        }
        NotifyTemplateSaveReqVO createReqVO = new NotifyTemplateSaveReqVO();
        createReqVO.setName("插件订阅到期提醒");
        createReqVO.setCode(REMIND_TEMPLATE_CODE);
        createReqVO.setNickname("系统");
        createReqVO.setContent("您租户的插件【{appNames}】订阅将于 {expireTime} 到期，请及时续订，以免影响使用。");
        createReqVO.setType(2);
        createReqVO.setStatus(0);
        createReqVO.setRemark("插件订阅到期前 7 天自动提醒（首次发送时自动创建）");
        notifyTemplateService.createNotifyTemplate(createReqVO);
        log.info("[ensureTenantTemplate][租户({}) 自建到期提醒站内信模板]", TenantContextHolder.getTenantId());
    }

}
