package com.shengyu.module.bpm.job;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.kernel.SyBpmOutboxDispatcher;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAssigneeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.framework.bpm.BpmTaskTrigger;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

/**
 * BPM 统一定时任务调度器：
 * 统一扫描并唤醒到期的「延迟等待（PerformType.timer）」与「延迟触发器（PerformType.trigger）」任务
 */
@Slf4j
@Component
@EnableScheduling
public class BpmTimerTaskJob implements com.shengyu.framework.bpm.core.spi.BpmTriggerScanSpi {

    @Resource
    private BpmTaskExtMapper bpmTaskExtMapper;

    @Resource
    private BpmEngine bpmEngine;

    @Autowired(required = false)
    private RedissonClient redissonClient;

    @Autowired(required = false)
    private SyBpmOutboxDispatcher syBpmOutboxDispatcher;

    @Resource
    private BpmTriggerLogMapper bpmTriggerLogMapper;

    @Resource
    private BpmTaskTrigger bpmTaskTrigger;

    @Resource
    private BpmTaskActorMapper bpmTaskActorMapper;

    @Resource
    private BpmExtInstanceMapper bpmExtInstanceMapper;

    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Resource
    private IBpmTransferConfigureService bpmTransferConfigureService;

    @Lazy
    @Resource
    private IBpmProcessTaskService processTaskService;

    @Lazy
    @Resource
    private com.shengyu.module.bpm.service.IBpmProcessMonitorService processMonitorService;

    @Autowired(required = false)
    private NotifyMessageSendApi notifyMessageSendApi;

    /**
     * 触发器最大自动重试次数，需与 BpmTaskTrigger 配置保持一致
     */
    @Value("${shengyu.bpm.trigger.max-retry:5}")
    private int triggerMaxRetry = 5;

    /**
     * 定时任务分布式锁：多实例部署时同一时刻仅一个实例执行，避免重复扫描/重复推进
     */
    private void runWithJobLock(String jobName, Runnable runnable) {
        if (redissonClient == null) {
            runnable.run();
            return;
        }
        RLock lock = redissonClient.getLock("bpm:job:" + jobName);
        boolean locked = false;
        try {
            locked = lock.tryLock(0, 55, TimeUnit.SECONDS);
            if (locked) {
                runnable.run();
            } else {
                log.debug("[BpmTimerTaskJob] 定时任务 {} 正在其它实例执行，跳过本轮", jobName);
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        } catch (Exception e) {
            log.error("[BpmTimerTaskJob] 定时任务 {} 执行异常", jobName, e);
        } finally {
            if (locked && lock.isHeldByCurrentThread()) {
                lock.unlock();
            }
        }
    }

    @Scheduled(fixedDelay = 15000)
    public void scanAndExecuteExpiredTasks() {
        runWithJobLock("timer-expired", this::doScanAndExecuteExpiredTasks);
    }

    private void doScanAndExecuteExpiredTasks() {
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
                bpmEngine.executeTask(taskId, systemCreator, null, false);
                log.info("[BpmTimerTaskJob] 延迟等待任务到期自动推进, taskId={}, instanceId={}",
                        taskId, task.getInstanceId());
            } else if (PerformType.trigger.eq(task.getPerformType())) {
                bpmEngine.executeTask(taskId, systemCreator, null, false);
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
        runWithJobLock("trigger-retry", this::doScanAndRetryFailedTriggers);
    }

    private void doScanAndRetryFailedTriggers() {
        int maxAttempts = triggerMaxRetry <= 0 ? 5 : triggerMaxRetry;
        AtomicReference<List<BpmTriggerLog>> ref = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                ref.set(bpmTriggerLogMapper.selectList(new LambdaQueryWrapper<BpmTriggerLog>()
                        .eq(BpmTriggerLog::getExecStatus, 2)
                        .lt(BpmTriggerLog::getRetryCount, maxAttempts)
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
            // 单租户异常隔离：某个租户失败不影响其它租户的重试
            try {
                TenantUtils.execute(logRecord.getTenantId(), () -> {
                    if (redissonClient != null) {
                        RLock lock = redissonClient.getLock("bpm:trigger:retry:" + logRecord.getId());
                        boolean locked = false;
                        try {
                            locked = lock.tryLock(0, 60, TimeUnit.SECONDS);
                            if (locked) {
                                bpmTaskTrigger.retryTriggerLog(logRecord);
                            }
                        } catch (InterruptedException e) {
                            Thread.currentThread().interrupt();
                        } finally {
                            if (locked && lock.isHeldByCurrentThread()) {
                                lock.unlock();
                            }
                        }
                    } else {
                        bpmTaskTrigger.retryTriggerLog(logRecord);
                    }
                });
            } catch (Exception e) {
                log.error("[BpmTimerTaskJob] 触发器重试失败, logId={}, tenantId={}", logRecord.getId(), logRecord.getTenantId(), e);
            }
        }
    }

    /**
     * Outbox 补偿：扫描长时间停留在 PENDING(0) 的触发器日志（进程重启/锁冲突/执行中断），重新执行并推进节点
     */
    @Scheduled(fixedDelay = 30000)
    public void scanAndRecoverPendingTriggers() {
        runWithJobLock("trigger-outbox", this::doScanAndRecoverPendingTriggers);
    }

    /**
     * SyBpm 内核 Outbox 事件消费调度（Stage C）：定期投递 sy_bpm_outbox_event 待处理事件
     */
    @Scheduled(fixedDelay = 15000)
    public void dispatchKernelOutboxEvents() {
        if (syBpmOutboxDispatcher == null) {
            return;
        }
        runWithJobLock("sybpm-kernel-outbox", () ->
                TenantUtils.executeIgnore(() -> syBpmOutboxDispatcher.dispatchPending(50))
        );
    }

    private void doScanAndRecoverPendingTriggers() {
        int maxAttempts = triggerMaxRetry <= 0 ? 5 : triggerMaxRetry;
        Date staleBefore = new Date(System.currentTimeMillis() - 180_000L);
        AtomicReference<List<BpmTriggerLog>> ref = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                ref.set(bpmTriggerLogMapper.selectList(new LambdaQueryWrapper<BpmTriggerLog>()
                        .eq(BpmTriggerLog::getExecStatus, 0)
                        .lt(BpmTriggerLog::getRetryCount, maxAttempts)
                        .le(BpmTriggerLog::getCreateTime, staleBefore)
                        .last("LIMIT 50")))
        );
        List<BpmTriggerLog> pendingList = ref.get();
        if (CollUtil.isEmpty(pendingList)) {
            return;
        }
        for (BpmTriggerLog logRecord : pendingList) {
            if (logRecord.getTenantId() == null) {
                continue;
            }
            if (!bpmTaskTrigger.isOutboxStale(logRecord, System.currentTimeMillis())) {
                continue;
            }
            try {
                TenantUtils.execute(logRecord.getTenantId(), () -> {
                    if (redissonClient != null) {
                        RLock lock = redissonClient.getLock("bpm:trigger:recover:" + logRecord.getId());
                        boolean locked = false;
                        try {
                            locked = lock.tryLock(0, 60, TimeUnit.SECONDS);
                            if (locked) {
                                bpmTaskTrigger.recoverPendingTriggerLog(logRecord);
                            }
                        } catch (InterruptedException e) {
                            Thread.currentThread().interrupt();
                        } finally {
                            if (locked && lock.isHeldByCurrentThread()) {
                                lock.unlock();
                            }
                        }
                    } else {
                        bpmTaskTrigger.recoverPendingTriggerLog(logRecord);
                    }
                });
            } catch (Exception e) {
                log.error("[BpmTimerTaskJob] Outbox 补偿执行失败, logId={}, tenantId={}", logRecord.getId(), logRecord.getTenantId(), e);
            }
        }
    }

    /**
     * 扫描人工审批任务的临近预警（remindTime）与超时自动处理/升级（expireTime）
     */
    @Override
    public int retryFailedTriggers() {
        scanAndRetryFailedTriggers();
        return 0;
    }

    @Override
    public int recoverPendingTriggers() {
        scanAndRecoverPendingTriggers();
        return 0;
    }

    @Scheduled(fixedDelay = 30000)
    public void scanAndHandleApprovalTimeoutsAndReminds() {
        runWithJobLock("approval-timeout", this::doScanAndHandleApprovalTimeoutsAndReminds);
    }

    private void doScanAndHandleApprovalTimeoutsAndReminds() {
        Date now = new Date();
        // 1. 临近超时预警提醒
        AtomicReference<List<BpmTask>> remindRef = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                remindRef.set(bpmTaskExtMapper.selectList(new LambdaQueryWrapper<BpmTask>()
                        .notIn(BpmTask::getPerformType, Arrays.asList(
                                PerformType.timer.getValue(),
                                PerformType.trigger.getValue()
                        ))
                        .isNotNull(BpmTask::getRemindTime)
                        .le(BpmTask::getRemindTime, now)
                        .and(w -> w.isNull(BpmTask::getRemindRepeat).or().lt(BpmTask::getRemindRepeat, 3))
                        .last("LIMIT 50")))
        );
        if (CollUtil.isNotEmpty(remindRef.get())) {
            for (BpmTask task : remindRef.get()) {
                try {
                    handleSingleRemind(task, now);
                } catch (Exception e) {
                    log.error("[BpmTimerTaskJob] 处理任务提醒失败, taskId={}, tenantId={}", task.getId(), task.getTenantId(), e);
                }
            }
        }

        // 2. 超时自动审批 / 升级主管 / 自动转办（按任务 ID 游标分页扫描，防止手动逾期任务占满 LIMIT 饿死自动超时任务）
        Long lastTimeoutTaskId = null;
        for (int page = 0; page < 20; page++) {
            final Long cursorId = lastTimeoutTaskId;
            AtomicReference<List<BpmTask>> timeoutRef = new AtomicReference<>();
            TenantUtils.executeIgnore(() ->
                    timeoutRef.set(bpmTaskExtMapper.selectList(new LambdaQueryWrapper<BpmTask>()
                            .notIn(BpmTask::getPerformType, Arrays.asList(
                                    PerformType.timer.getValue(),
                                    PerformType.trigger.getValue()
                            ))
                            .isNotNull(BpmTask::getExpireTime)
                            .le(BpmTask::getExpireTime, now)
                            .gt(cursorId != null, BpmTask::getId, cursorId)
                            .orderByAsc(BpmTask::getId)
                            .last("LIMIT 100")))
            );
            List<BpmTask> batch = timeoutRef.get();
            if (CollUtil.isEmpty(batch)) {
                break;
            }
            for (BpmTask task : batch) {
                lastTimeoutTaskId = task.getId();
                try {
                    handleSingleApprovalTimeout(task, now);
                } catch (Exception e) {
                    log.error("[BpmTimerTaskJob] 处理任务超时失败, taskId={}, tenantId={}", task.getId(), task.getTenantId(), e);
                }
            }
            if (batch.size() < 100) {
                break;
            }
        }
    }

    private void handleSingleRemind(BpmTask task, Date now) {
        if (task.getId() == null || task.getTenantId() == null) {
            return;
        }
        TenantUtils.execute(task.getTenantId(), () -> {
            List<BpmTaskActor> actors = bpmTaskActorMapper.selectListByTaskIds(Collections.singletonList(task.getId()));
            BpmExtInstance extInst = bpmExtInstanceMapper.selectById(task.getInstanceId());
            String processName = extInst != null && StrUtil.isNotBlank(extInst.getProcessName())
                    ? extInst.getProcessName() : "审批流程#" + task.getInstanceId();
            if (CollUtil.isNotEmpty(actors) && notifyMessageSendApi != null) {
                java.util.Set<Long> targetUserIds = bpmSystemUserHelper.resolveTaskActorUserIds(actors);
                for (Long uid : targetUserIds) {
                    try {
                        NotifySendSingleToUserReqDTO reqDTO = new NotifySendSingleToUserReqDTO();
                        reqDTO.setUserId(uid);
                        reqDTO.setTemplateCode("bpm-task-timeout-remind");
                        Map<String, Object> params = new HashMap<>();
                        params.put("processName", processName);
                        params.put("nodeName", StrUtil.blankToDefault(task.getTaskName(), "当前节点"));
                        reqDTO.setTemplateParams(params);
                        notifyMessageSendApi.sendSingleMessageToAdmin(reqDTO);
                    } catch (Exception ignored) {
                    }
                }
            }
            BpmTask update = new BpmTask();
            update.setId(task.getId());
            update.setRemindRepeat((task.getRemindRepeat() == null ? 0 : task.getRemindRepeat()) + 1);
            update.setRemindTime(new Date(now.getTime() + 30 * 60 * 1000L));
            bpmTaskExtMapper.updateById(update);
        });
    }

    private void handleSingleApprovalTimeout(BpmTask task, Date now) {
        Long taskId = task.getId();
        Long tenantId = task.getTenantId();
        if (taskId == null || tenantId == null) {
            return;
        }
        // 每个超时任务独立 traceId，确保自动升级/转办产生的触发器日志与审计日志可串联
        com.shengyu.module.bpm.framework.bpm.BpmTraceUtils.clear();
        com.shengyu.module.bpm.framework.bpm.BpmTraceUtils.currentTraceId();
        try {
            String tenantIdStr = String.valueOf(tenantId);
            Runnable runner = () -> TenantUtils.execute(tenantId, () -> {
                ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(task.getInstanceId());
                NodeModel nodeModel = processModel != null ? processModel.getNode(task.getTaskKey()) : null;
                if (nodeModel == null || !Boolean.TRUE.equals(nodeModel.getTermAuto())) {
                    return;
                }
                BpmCreator systemCreator = BpmCreator.of(tenantIdStr, "0", "系统超时调度");
                Integer termMode = nodeModel.getTermMode();
                if (termMode == null) {
                    bpmEngine.runtimeService().timeout(task.getInstanceId(), task, systemCreator, false);
                } else if (Objects.equals(termMode, 0)) {
                    bpmEngine.autoCompleteTask(taskId, systemCreator, false);
                } else if (Objects.equals(termMode, 1)) {
                    bpmEngine.autoRejectTask(task, systemCreator, false);
                } else if (Objects.equals(termMode, 2)) {
                    // 自动升级上级主管
                    escalateOrTransferTimeoutTask(task, nodeModel, true, now);
                } else if (Objects.equals(termMode, 3)) {
                    // 自动转办（优先查 transferConfigure，其次节点兜底人）
                    escalateOrTransferTimeoutTask(task, nodeModel, false, now);
                }
            });

            if (redissonClient != null) {
                RLock lock = redissonClient.getLock("bpm:approval:timeout:" + taskId);
                boolean locked = false;
                try {
                    locked = lock.tryLock(0, 60, TimeUnit.SECONDS);
                    if (locked) {
                        runner.run();
                    }
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                } catch (Exception e) {
                    log.error("[BpmTimerTaskJob] 处理人工任务超时失败, taskId={}", taskId, e);
                } finally {
                    if (locked && lock.isHeldByCurrentThread()) {
                        lock.unlock();
                    }
                }
            } else {
                try {
                    runner.run();
                } catch (Exception e) {
                    log.error("[BpmTimerTaskJob] 处理人工任务超时失败, taskId={}", taskId, e);
                }
            }
        } finally {
            com.shengyu.module.bpm.framework.bpm.BpmTraceUtils.clear();
        }
    }

    private void escalateOrTransferTimeoutTask(BpmTask task, NodeModel nodeModel, boolean escalateToLeader, Date now) {
        List<BpmTaskActor> actors = bpmTaskActorMapper.selectListByTaskIds(Collections.singletonList(task.getId()));
        if (CollUtil.isEmpty(actors)) {
            recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", "节点无处理人，无法执行超时自动处理（" + modeLabel(escalateToLeader) + "）");
            extendExpireTime(task, now);
            return;
        }
        // 会签/多人节点：任务级转交只能指定一个目标，不能静默只升级第一个人，这里明确跳过并留痕
        if (actors.size() > 1) {
            String reason = "节点存在多个处理人（" + actors.size() + " 人），" + modeLabel(escalateToLeader) + "仅支持单人处理节点，已跳过本次自动处理";
            log.warn("[BpmTimerTaskJob] {}, taskId={}", reason, task.getId());
            recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", reason);
            extendExpireTime(task, now);
            return;
        }
        BpmTaskActor firstActor = actors.get(0);
        if (firstActor.getActorType() != null && !com.shengyu.framework.bpm.common.enums.ActorType.user.eq(firstActor.getActorType())) {
            String reason = "节点当前为角色/部门待认领任务（actorType=" + firstActor.getActorType() + "），" + modeLabel(escalateToLeader) + "仅支持具体人员节点，已跳过";
            log.warn("[BpmTimerTaskJob] {}, taskId={}", reason, task.getId());
            recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", reason);
            extendExpireTime(task, now);
            return;
        }
        String currentActorId = firstActor.getActorId();
        String targetUserId = null;
        String targetUserName = null;
        if (escalateToLeader) {
            AdminUserRespDTO currentUser = bpmSystemUserHelper.getUser(currentActorId);
            if (currentUser != null && currentUser.getDeptId() != null) {
                AdminUserRespDTO leader = bpmSystemUserHelper.getDeptLeader(currentUser.getDeptId());
                if (leader != null && !Objects.equals(String.valueOf(leader.getId()), currentActorId)) {
                    targetUserId = String.valueOf(leader.getId());
                    targetUserName = leader.getNickname();
                } else {
                    List<AdminUserRespDTO> ancestors = bpmSystemUserHelper.getAncestorDeptLeaders(currentUser.getDeptId(), 2);
                    for (AdminUserRespDTO anc : ancestors) {
                        if (!Objects.equals(String.valueOf(anc.getId()), currentActorId)) {
                            targetUserId = String.valueOf(anc.getId());
                            targetUserName = anc.getNickname();
                            break;
                        }
                    }
                }
            }
        } else {
            BpmExtInstance extInst = bpmExtInstanceMapper != null ? bpmExtInstanceMapper.selectById(task.getInstanceId()) : null;
            Long processId = extInst != null ? extInst.getProcessId() : null;
            TaskTransferVO transferVO = bpmTransferConfigureService.getTaskTransfer(currentActorId, processId);
            if (transferVO != null && StrUtil.isNotBlank(transferVO.getId())) {
                targetUserId = transferVO.getId();
                targetUserName = transferVO.getUsername();
            } else if (nodeModel.getExtendConfig() != null) {
                Object fallbackObj = nodeModel.getExtendConfig().get("timeoutFallbackUserId");
                if (fallbackObj != null && StrUtil.isNotBlank(String.valueOf(fallbackObj))) {
                    targetUserId = String.valueOf(fallbackObj);
                    AdminUserRespDTO u = bpmSystemUserHelper.getUser(targetUserId);
                    targetUserName = u != null ? u.getNickname() : targetUserId;
                }
            }
        }

        if (StrUtil.isNotBlank(targetUserId)) {
            TaskTransferDTO dto = new TaskTransferDTO();
            dto.setTaskId(task.getId());
            dto.setType(0);
            dto.setContent(escalateToLeader ? "审批超时自动升级至上级主管" : "审批超时自动转办");
            TaskAssigneeDTO assignee = new TaskAssigneeDTO();
            assignee.setUserId(targetUserId);
            assignee.setUsername(StrUtil.blankToDefault(targetUserName, targetUserId));
            dto.setAssigneeList(Collections.singletonList(assignee));
            boolean success = false;
            try {
                success = processTaskService.transfer(dto, true);
            } catch (Exception e) {
                recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", modeLabel(escalateToLeader) + "失败：" + e.getMessage());
                extendExpireTime(task, now);
                throw e;
            }
            if (success) {
                recordTimeoutAudit(task, escalateToLeader ? "TIMEOUT_ESCALATE" : "TIMEOUT_TRANSFER",
                        modeLabel(escalateToLeader) + "，处理人由 " + currentActorId + " 变更为 " + targetUserId + "（" + targetUserName + "）");
            } else {
                recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", modeLabel(escalateToLeader) + "未生效，请检查节点处理人状态");
            }
        } else {
            // 找不到升级/转办目标时留痕，便于运维在“干预审计”里定位为什么超时节点没有变化
            String reason = (escalateToLeader
                    ? "未找到处理人 " + currentActorId + " 的上级主管"
                    : "未找到处理人 " + currentActorId + " 的有效代理配置或兜底处理人");
            log.warn("[BpmTimerTaskJob] 超时自动处理无目标, taskId={}, reason={}", task.getId(), reason);
            recordTimeoutAudit(task, "TIMEOUT_NO_TARGET", reason);
        }
        // 顺延 expireTime 24 小时，避免下一轮 30s 调度重复触发（留痕后仍顺延，避免前台任务被反复扫描）
        extendExpireTime(task, now);
    }

    private void extendExpireTime(BpmTask task, Date now) {
        BpmTask update = new BpmTask();
        update.setId(task.getId());
        update.setExpireTime(new Date(now.getTime() + 24 * 60 * 60 * 1000L));
        bpmTaskExtMapper.updateById(update);
    }

    private String modeLabel(boolean escalateToLeader) {
        return escalateToLeader ? "超时升级上级主管" : "超时自动转办";
    }

    private void recordTimeoutAudit(BpmTask task, String actionType, String reason) {
        if (processMonitorService == null || task == null) {
            return;
        }
        try {
            processMonitorService.recordAuditLog(task.getInstanceId(), task.getId(), actionType, reason, null, null);
        } catch (Exception e) {
            log.warn("[BpmTimerTaskJob] 写入超时处理审计失败, taskId={}, err={}", task.getId(), e.getMessage());
        } finally {
            // 清理线程绑定的 traceId，避免调度线程后续处理其它任务时串链
            com.shengyu.module.bpm.framework.bpm.BpmTraceUtils.clear();
        }
    }
}
