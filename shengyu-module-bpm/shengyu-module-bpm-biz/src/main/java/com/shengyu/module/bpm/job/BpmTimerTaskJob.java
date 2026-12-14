package com.shengyu.module.bpm.job;

import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.FlowTaskTrigger;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

/**
 * BPM 统一定时任务调度器：
 * 统一扫描并唤醒到期的「延迟等待（PerformType.timer）」与「延迟触发器（PerformType.trigger）」任务
 */
@Slf4j
@Component
@EnableScheduling
public class BpmTimerTaskJob {

    @Resource
    private BpmTaskExtMapper bpmTaskExtMapper;

    @Resource
    private BpmEngine flowLongEngine;

    @Autowired(required = false)
    private RedissonClient redissonClient;

    @Resource
    private BpmTriggerLogMapper bpmTriggerLogMapper;

    @Resource
    private FlowTaskTrigger flowTaskTrigger;

    @Scheduled(fixedDelay = 15000)
    public void scanAndExecuteExpiredTasks() {
        AtomicReference<List<BpmTask>> ref = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                ref.set(bpmTaskExtMapper.selectList(new LambdaQueryWrapper<BpmTask>()
                        .in(BpmTask::getPerformType, Arrays.asList(
                                PerformType.timer.getValue(),
                                PerformType.trigger.getValue()
                        ))
                        .isNotNull(BpmTask::getExpireTime)
                        .le(BpmTask::getExpireTime, new Date())
                        .last("LIMIT 100")))
        );
        List<BpmTask> expiredTasks = ref.get();
        if (CollUtil.isEmpty(expiredTasks)) {
            return;
        }
        for (BpmTask task : expiredTasks) {
            processSingleTask(task);
        }
    }

    private void processSingleTask(BpmTask task) {
        Long taskId = task.getId();
        Long tenantId = task.getTenantId();
        if (taskId == null || tenantId == null) {
            return;
        }
        String tenantIdStr = String.valueOf(tenantId);

        Runnable runner = () -> TenantUtils.execute(tenantId, () -> {
            BpmCreator systemCreator = BpmCreator.of(tenantIdStr, "0", "系统定时调度");
            if (PerformType.timer.eq(task.getPerformType())) {
                flowLongEngine.executeTask(taskId, systemCreator, null, false);
                log.info("[BpmTimerTaskJob] 延迟等待任务到期自动推进, taskId={}, instanceId={}",
                        taskId, task.getInstanceId());
            } else if (PerformType.trigger.eq(task.getPerformType())) {
                flowLongEngine.executeTask(taskId, systemCreator, null, false);
                log.info("[BpmTimerTaskJob] 延迟触发器任务到期执行, taskId={}, instanceId={}",
                        taskId, task.getInstanceId());
            }
        });

        if (redissonClient != null) {
            RLock lock = redissonClient.getLock("bpm:timer:task:" + taskId);
            boolean locked = false;
            try {
                locked = lock.tryLock(0, 60, TimeUnit.SECONDS);
                if (locked) {
                    runner.run();
                }
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            } catch (Exception e) {
                log.error("[BpmTimerTaskJob] 推进到期任务失败, taskId={}", taskId, e);
            } finally {
                if (locked && lock.isHeldByCurrentThread()) {
                    lock.unlock();
                }
            }
        } else {
            try {
                runner.run();
            } catch (Exception e) {
                log.error("[BpmTimerTaskJob] 推进到期任务失败, taskId={}", taskId, e);
            }
        }
    }

    /**
     * 扫描并自动退避重试失败待重试的触发器审计记录（exec_status = 2）
     */
    @Scheduled(fixedDelay = 30000)
    public void scanAndRetryFailedTriggers() {
        AtomicReference<List<BpmTriggerLog>> ref = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                ref.set(bpmTriggerLogMapper.selectList(new LambdaQueryWrapper<BpmTriggerLog>()
                        .eq(BpmTriggerLog::getExecStatus, 2)
                        .lt(BpmTriggerLog::getRetryCount, 3)
                        .le(BpmTriggerLog::getNextRetryTime, new Date())
                        .last("LIMIT 50")))
        );
        List<BpmTriggerLog> retryList = ref.get();
        if (CollUtil.isEmpty(retryList)) {
            return;
        }
        for (BpmTriggerLog logRecord : retryList) {
            if (logRecord.getTenantId() == null) {
                continue;
            }
            TenantUtils.execute(logRecord.getTenantId(), () -> {
                if (redissonClient != null) {
                    RLock lock = redissonClient.getLock("bpm:trigger:retry:" + logRecord.getId());
                    boolean locked = false;
                    try {
                        locked = lock.tryLock(0, 60, TimeUnit.SECONDS);
                        if (locked) {
                            flowTaskTrigger.retryTriggerLog(logRecord);
                        }
                    } catch (InterruptedException e) {
                        Thread.currentThread().interrupt();
                    } finally {
                        if (locked && lock.isHeldByCurrentThread()) {
                            lock.unlock();
                        }
                    }
                } else {
                    flowTaskTrigger.retryTriggerLog(logRecord);
                }
            });
        }
    }
}
