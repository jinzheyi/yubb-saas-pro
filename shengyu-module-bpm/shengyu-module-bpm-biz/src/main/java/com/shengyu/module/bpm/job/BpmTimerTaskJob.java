package com.shengyu.module.bpm.job;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.core.BpmEngine;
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
import com.shengyu.module.bpm.framework.bpm.FlowTaskTrigger;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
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

    @Autowired(required = false)
    private NotifyMessageSendApi notifyMessageSendApi;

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

    /**
     * 扫描人工审批任务的临近预警（remindTime）与超时自动处理/升级（expireTime）
     */
    @Scheduled(fixedDelay = 30000)
    public void scanAndHandleApprovalTimeoutsAndReminds() {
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
                handleSingleRemind(task, now);
            }
        }

        // 2. 超时自动审批 / 升级主管 / 自动转办
        AtomicReference<List<BpmTask>> timeoutRef = new AtomicReference<>();
        TenantUtils.executeIgnore(() ->
                timeoutRef.set(bpmTaskExtMapper.selectList(new LambdaQueryWrapper<BpmTask>()
                        .notIn(BpmTask::getPerformType, Arrays.asList(
                                PerformType.timer.getValue(),
                                PerformType.trigger.getValue()
                        ))
                        .isNotNull(BpmTask::getExpireTime)
                        .le(BpmTask::getExpireTime, now)
                        .last("LIMIT 50")))
        );
        if (CollUtil.isNotEmpty(timeoutRef.get())) {
            for (BpmTask task : timeoutRef.get()) {
                handleSingleApprovalTimeout(task, now);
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
                for (BpmTaskActor actor : actors) {
                    try {
                        Long uid = Long.parseLong(actor.getActorId());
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
        String tenantIdStr = String.valueOf(tenantId);
        Runnable runner = () -> TenantUtils.execute(tenantId, () -> {
            ProcessModel processModel = flowLongEngine.runtimeService().getProcessModelByInstanceId(task.getInstanceId());
            NodeModel nodeModel = processModel != null ? processModel.getNode(task.getTaskKey()) : null;
            if (nodeModel == null || !Boolean.TRUE.equals(nodeModel.getTermAuto())) {
                return;
            }
            BpmCreator systemCreator = BpmCreator.of(tenantIdStr, "0", "系统超时调度");
            Integer termMode = nodeModel.getTermMode();
            if (termMode == null) {
                flowLongEngine.runtimeService().timeout(task.getInstanceId(), task, systemCreator, false);
            } else if (Objects.equals(termMode, 0)) {
                flowLongEngine.autoCompleteTask(taskId, systemCreator, false);
            } else if (Objects.equals(termMode, 1)) {
                flowLongEngine.autoRejectTask(task, systemCreator, false);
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
    }

    private void escalateOrTransferTimeoutTask(BpmTask task, NodeModel nodeModel, boolean escalateToLeader, Date now) {
        List<BpmTaskActor> actors = bpmTaskActorMapper.selectListByTaskIds(Collections.singletonList(task.getId()));
        if (CollUtil.isEmpty(actors)) {
            return;
        }
        String currentActorId = actors.get(0).getActorId();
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
            TaskTransferVO transferVO = bpmTransferConfigureService.getTaskTransfer(currentActorId);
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
            processTaskService.transfer(dto, true);
        }
        // 顺延 expireTime 24 小时，避免下一轮 30s 调度重复触发
        BpmTask update = new BpmTask();
        update.setId(task.getId());
        update.setExpireTime(new Date(now.getTime() + 24 * 60 * 60 * 1000L));
        bpmTaskExtMapper.updateById(update);
    }
}
