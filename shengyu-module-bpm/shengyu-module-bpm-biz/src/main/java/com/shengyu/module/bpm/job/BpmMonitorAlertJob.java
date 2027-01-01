package com.shengyu.module.bpm.job;

import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.framework.bpm.BpmMonitorAlertProperties;
import com.shengyu.module.bpm.framework.bpm.BpmTraceUtils;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RBucket;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.text.SimpleDateFormat;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;
import java.util.concurrent.atomic.AtomicReference;

/**
 * BPM 监控告警任务：扫描在途逾期、触发器异常积压、触发器死信，达到阈值时给配置的接收人发送站内信。
 * 可通过 shengyu.bpm.monitor.alert.* 配置开关、阈值、接收人与最小告警间隔。
 */
@Slf4j
@Component
@EnableScheduling
public class BpmMonitorAlertJob {

    private static final String THROTTLE_KEY = "bpm:monitor:alert:throttle";

    @Resource
    private BpmMonitorAlertProperties alertProperties;

    @Lazy
    @Resource
    private IBpmProcessMonitorService processMonitorService;

    @Autowired(required = false)
    private NotifyMessageSendApi notifyMessageSendApi;

    @Autowired(required = false)
    private RedissonClient redissonClient;

    @Resource
    private BpmProcessExtMapper bpmProcessExtMapper;

    private final AtomicLong lastAlertAt = new AtomicLong(0L);

    @Scheduled(fixedDelay = 60000)
    public void scanAndSendMonitorAlerts() {
        if (alertProperties == null || !alertProperties.isEnabled()) {
            return;
        }
        if (CollUtil.isEmpty(alertProperties.getReceiverUserIds())) {
            log.debug("[BpmMonitorAlertJob] 未配置告警接收人，跳过告警扫描");
            return;
        }
        if (!tryAcquireThrottle()) {
            return;
        }
        try {
            AtomicReference<List<Long>> tenantIdsRef = new AtomicReference<>();
            TenantUtils.executeIgnore(() -> {
                List<BpmProcess> processes = bpmProcessExtMapper.selectList(
                        new LambdaQueryWrapper<BpmProcess>().select(BpmProcess::getTenantId));
                List<Long> ids = processes == null ? java.util.Collections.emptyList() : processes.stream()
                        .map(BpmProcess::getTenantId)
                        .filter(java.util.Objects::nonNull)
                        .distinct()
                        .collect(java.util.stream.Collectors.toList());
                tenantIdsRef.set(ids);
            });
            List<Long> tenantIds = tenantIdsRef.get();
            if (CollUtil.isEmpty(tenantIds)) {
                releaseThrottle();
                return;
            }
            boolean anyAlert = false;
            for (Long tenantId : tenantIds) {
                List<String> tenantAlerts = new ArrayList<>();
                TenantUtils.execute(tenantId, () -> {
                    List<String> found = evaluateAlerts();
                    if (CollUtil.isNotEmpty(found)) {
                        tenantAlerts.addAll(found);
                        doSendAlerts(found);
                    }
                });
                if (!tenantAlerts.isEmpty()) {
                    anyAlert = true;
                }
            }
            if (!anyAlert) {
                // 本轮无告警：释放节流，下一轮可及时感知新告警
                releaseThrottle();
            }
        } catch (Exception e) {
            log.error("[BpmMonitorAlertJob] 评估监控告警指标失败", e);
            releaseThrottle();
        }
    }

    /**
     * 根据当前监控指标与阈值生成告警文案（无告警返回空列表）
     */
    public List<String> evaluateAlerts() {
        List<String> alerts = new ArrayList<>();
        if (processMonitorService == null || alertProperties == null) {
            return alerts;
        }
        MonitorMetricsVO metrics = processMonitorService.getMonitorMetrics();
        if (metrics == null) {
            return alerts;
        }
        long overdue = metrics.getRunningOverdueCount() == null ? 0L : metrics.getRunningOverdueCount();
        if (overdue >= alertProperties.getOverdueThreshold()) {
            alerts.add("在途逾期实例 " + overdue + " 个（阈值 " + alertProperties.getOverdueThreshold() + "）");
        }
        long triggerError = metrics.getTriggerErrorCount() == null ? 0L : metrics.getTriggerErrorCount();
        if (triggerError >= alertProperties.getTriggerErrorThreshold()) {
            alerts.add("触发器异常实例 " + triggerError + " 个（阈值 " + alertProperties.getTriggerErrorThreshold() + "）");
        }
        long deadLetter = metrics.getTriggerDeadLetterCount() == null ? 0L : metrics.getTriggerDeadLetterCount();
        if (deadLetter >= alertProperties.getDeadLetterThreshold()) {
            alerts.add("触发器死信（彻底失败）" + deadLetter + " 条（阈值 " + alertProperties.getDeadLetterThreshold() + "）");
        }
        return alerts;
    }

    /**
     * 发送告警：站内信通知配置的接收人 + 写入审计日志留痕
     */
    public void sendAlerts(List<String> alerts) {
        if (CollUtil.isEmpty(alerts)) {
            return;
        }
        Long tenantId = com.shengyu.framework.tenant.core.context.TenantContextHolder.getTenantId();
        Long effectiveTenantId = tenantId != null ? tenantId : 1L;
        TenantUtils.execute(effectiveTenantId, () -> doSendAlerts(alerts));
    }

    private void doSendAlerts(List<String> alerts) {
        String content = String.join("；", alerts);
        Date now = new Date();
        String alertTime = new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(now);
        log.warn("[BpmMonitorAlertJob] 触发流程监控告警: {}", content);
        if (notifyMessageSendApi != null) {
            Map<String, Object> params = new HashMap<>(4);
            params.put("alertTitle", "流程引擎监控告警");
            params.put("alertContent", content);
            params.put("alertTime", alertTime);
            for (Long userId : alertProperties.getReceiverUserIds()) {
                if (userId == null) {
                    continue;
                }
                try {
                    NotifySendSingleToUserReqDTO reqDTO = new NotifySendSingleToUserReqDTO();
                    reqDTO.setUserId(userId);
                    reqDTO.setTemplateCode(alertProperties.getTemplateCode());
                    reqDTO.setTemplateParams(params);
                    notifyMessageSendApi.sendSingleMessageToAdmin(reqDTO);
                } catch (Exception e) {
                    log.warn("[BpmMonitorAlertJob] 发送告警站内信失败, userId={}, err={}", userId, e.getMessage());
                }
            }
        } else {
            log.warn("[BpmMonitorAlertJob] NotifyMessageSendApi 不可用，仅记录告警日志");
        }
        try {
            BpmTraceUtils.clear();
            processMonitorService.recordAuditLog(null, null, "MONITOR_ALERT", content, null, alerts);
        } catch (Exception e) {
            log.warn("[BpmMonitorAlertJob] 写入告警审计日志失败: {}", e.getMessage());
        } finally {
            BpmTraceUtils.clear();
        }
    }

    private boolean tryAcquireThrottle() {
        long intervalMs = Math.max(1, alertProperties.getIntervalMinutes()) * 60_000L;
        if (redissonClient != null) {
            try {
                RBucket<String> bucket = redissonClient.getBucket(THROTTLE_KEY);
                return bucket.setIfAbsent("1", Duration.ofMillis(intervalMs));
            } catch (Exception e) {
                log.debug("[BpmMonitorAlertJob] Redis 节流不可用，降级为本地节流: {}", e.getMessage());
            }
        }
        long last = lastAlertAt.get();
        long now = System.currentTimeMillis();
        if (last > 0 && now - last < intervalMs) {
            return false;
        }
        return lastAlertAt.compareAndSet(last, now);
    }

    private void releaseThrottle() {
        if (redissonClient != null) {
            try {
                redissonClient.getBucket(THROTTLE_KEY).delete();
                return;
            } catch (Exception ignored) {
                // ignore
            }
        }
        lastAlertAt.set(0L);
    }
}
