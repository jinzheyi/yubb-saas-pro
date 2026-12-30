package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.map.MapUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.BooleanUtil;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.enums.ApprovalActionType;
import com.shengyu.framework.bpm.common.enums.NodeSetType;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskEventType;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.BpmTypeConverter;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.listener.TaskListener;
import com.shengyu.framework.bpm.core.model.ApprovalContent;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.module.bpm.service.IBpmProcessApprovalService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

import jakarta.annotation.Resource;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.function.Supplier;
import java.util.stream.Collectors;

/**
 * 流程任务事件监听（记录审批历史、处理自动转办等，已剥离原 OA 同步逻辑）
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class BpmTaskListener implements TaskListener {

    @Resource
    private IBpmProcessApprovalService bpmProcessApprovalService;
    @Resource
    private BpmEngine bpmEngine;
    @Resource
    private IBpmTransferConfigureService bpmTransferConfigureService;
    @Resource
    private com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper bpmExtInstanceMapper;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private BpmNodeHandlerExecutor bpmNodeHandlerExecutor;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private ImBpmNotifySender imBpmNotifySender;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private BpmSystemUserHelper bpmSystemUserHelper;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private com.shengyu.module.bpm.dal.mysql.BpmQueryMapper bpmQueryMapper;

    @Override
    public boolean notify(TaskEventType eventType, Supplier<BpmTask> supplier, List<BpmTaskActor> taskActors,
                          NodeModel nodeModel, BpmCreator bpmCreator, boolean isMonitor) {
        log.debug("[BpmTaskListener] 任务事件: {}", eventType);
        if (TaskEventType.update == eventType) {
            return true;
        }

        BpmTask bpmTask = supplier.get();
        BpmCreator taskCreator = bpmCreator;
        if (Objects.isNull(taskCreator)) {
            LoginUser loginUser = UserSession.getLoginUser();
            if (loginUser == null) {
                taskCreator = BpmCreator.ADMIN;
            } else {
                taskCreator = BpmCreator.of(String.valueOf(loginUser.getId()), loginUser.getNickname());
            }
        }

        if (TaskEventType.create.eq(eventType) || TaskEventType.recreate.eq(eventType)
                || TaskEventType.reApproveCreate.eq(eventType)) {
            if (bpmNodeHandlerExecutor != null && bpmTask != null && nodeModel != null) {
                bpmNodeHandlerExecutor.executePreHandlers(nodeModel, bpmTask);
            }
            return handleCreateEvent(bpmTask, taskActors, nodeModel, taskCreator, isMonitor);
        }

        AtomicBoolean ccSystem = new AtomicBoolean(false);
        if (!TaskEventType.cc.eq(eventType) && !TaskEventType.createCc.eq(eventType)
                && !TaskEventType.circulate.eq(eventType) && !TaskEventType.createCirculate.eq(eventType)) {
            BpmHelper.removeLastApprovalId();
        }
        BpmProcessApproval approval = new BpmProcessApproval();
        PerformType performType = null;
        if (bpmTask != null) {
            approval.setInstanceId(bpmTask.getInstanceId());
            approval.setTenantId(bpmTask.getTenantId());
            approval.setTaskId(bpmTask.getId());
            if (eventType == TaskEventType.routeJump && nodeModel != null) {
                approval.setTaskName(bpmTask.getTaskName() + " -> 路由-> " + nodeModel.getNodeName());
            } else {
                approval.setTaskName(bpmTask.getTaskName());
            }
            performType = PerformType.get(bpmTask.getPerformType());
            if (performType == PerformType.start && eventType == TaskEventType.start) {
                approval.setType(ApprovalActionType.START.getCode());
                ApprovalContent startContent = new ApprovalContent();
                fillOperatorProfile(startContent, taskCreator);
                approval.setContent(BpmTypeConverter.toFlowApprovalContent(startContent));
            } else {
                if (performType == PerformType.start
                        && (eventType == TaskEventType.complete || eventType == TaskEventType.restart)) {
                    // 发起人节点重新提交（驳回/撤回后再次提交）
                    approval.setType(ApprovalActionType.RESUBMIT.getCode());
                }
                NodeModel currentNodeModel = getNodeModel(bpmTask, nodeModel);
                boolean saveContent = false;
                ApprovalContent content = new ApprovalContent();
                ApprovalContent opinion = BpmHelper.getProcessApprovalOpinion();
                if (Objects.nonNull(opinion)) {
                    BpmHelper.removeProcessApprovalOpinion();
                    if (CharSequenceUtil.isNotBlank(opinion.getOpinion())) {
                        content.setOpinion(opinion.getOpinion());
                    }
                    if (CollUtil.isNotEmpty(opinion.getFileArgs())) {
                        content.setFileArgs(opinion.getFileArgs());
                    }
                    if (CharSequenceUtil.isNotBlank(opinion.getSignatureUrl())) {
                        content.setSignatureUrl(opinion.getSignatureUrl());
                    }
                    if (CharSequenceUtil.isNotBlank(opinion.getSubFormSnapshot())) {
                        // 节点附加子表单快照（多挂载 {subForms:[...]} / 旧单挂载格式），随审批记录持久化
                        content.setSubFormSnapshot(opinion.getSubFormSnapshot());
                    }
                    saveContent = true;
                }
                if (TaskEventType.cc.eq(eventType) || TaskEventType.circulate.eq(eventType)) {
                    if (currentNodeModel != null) {
                        content.setNodeUserList(currentNodeModel.getNodeAssigneeList());
                        content.setReceivers(currentNodeModel.getNodeAssigneeList());
                    }
                    saveContent = true;
                } else if (TaskEventType.createCc.eq(eventType) || TaskEventType.createCirculate.eq(eventType)) {
                    if (CollUtil.isNotEmpty(taskActors)) {
                        List<NodeAssignee> nodeAssigneeList = taskActors.stream().map(NodeAssignee::of).collect(Collectors.toList());
                        content.setNodeUserList(nodeAssigneeList);
                        content.setReceivers(nodeAssigneeList);
                        nodeAssigneeList.stream().findFirst().ifPresent(na -> {
                            Map<String, Object> ext = na.getExtendConfig();
                            if (MapUtil.isNotEmpty(ext) && ext.get("ccSystem") != null) {
                                ccSystem.set(BooleanUtil.toBoolean(String.valueOf(ext.get("ccSystem"))));
                            }
                        });
                    }
                    if (content.getOpinion() == null) {
                        if (!ccSystem.get()) {
                            content.setOpinion(TaskEventType.createCc.eq(eventType) ? "手动发起抄送任务" : "手动发起传阅任务");
                        }
                        saveContent = true;
                    }
                } else if (TaskEventType.removeTaskActor.eq(eventType)) {
                    if (CollUtil.isNotEmpty(taskActors)) {
                        List<NodeAssignee> removedList = taskActors.stream().map(NodeAssignee::of).collect(Collectors.toList());
                        content.setNodeUserList(removedList);
                        if (CharSequenceUtil.isBlank(content.getOpinion())) {
                            String names = taskActors.stream()
                                    .map(a -> CharSequenceUtil.isNotBlank(a.getActorName()) ? a.getActorName() : a.getActorId())
                                    .collect(Collectors.joining("、"));
                            content.setOpinion("减签移除审批人：" + names);
                        }
                    }
                    saveContent = true;
                }
                String callProcess = currentNodeModel != null ? currentNodeModel.getCallProcess() : null;
                if (StringUtils.hasLength(callProcess)) {
                    content.setCallProcess(callProcess);
                    saveContent = true;
                }
                if (fillOperatorProfile(content, taskCreator)) {
                    saveContent = true;
                }
                if (saveContent) {
                    approval.setContent(BpmTypeConverter.toFlowApprovalContent(content));
                }
            }
            approval.setTaskKey(bpmTask.getTaskKey());
        }

        approval.setCreateId(taskCreator.getCreateId());
        approval.setCreateBy(taskCreator.getCreateBy());
        if (approval.getType() == null) {
            if (ccSystem.get()) {
                eventType = TaskEventType.cc;
            }
            approval.setType(ApprovalActionType.fromTaskEvent(eventType, performType).getCode());
        }
        boolean saved = bpmProcessApprovalService.save(approval);
        if (saved && approval.getId() != null
                && !TaskEventType.cc.eq(eventType)
                && !TaskEventType.createCc.eq(eventType)
                && !TaskEventType.circulate.eq(eventType)
                && !TaskEventType.createCirculate.eq(eventType)) {
            BpmHelper.setLastApprovalId(approval.getId());
        }
        if (imBpmNotifySender != null) {
            imBpmNotifySender.onTaskLifecycleEvent(eventType, bpmTask, taskActors, taskCreator);
        }
        return saved;
    }

    private boolean fillOperatorProfile(ApprovalContent content, BpmCreator creator) {
        if (content == null || creator == null || bpmSystemUserHelper == null) {
            return false;
        }
        try {
            com.shengyu.module.system.api.user.dto.AdminUserRespDTO user = bpmSystemUserHelper.getUser(creator.getCreateId());
            if (user == null) {
                return false;
            }
            boolean changed = false;
            if (CharSequenceUtil.isNotBlank(user.getAvatar())) {
                content.setOperatorAvatar(user.getAvatar());
                changed = true;
            }
            String deptName = null;
            if (bpmQueryMapper != null && user.getId() != null) {
                List<String> deptNames = bpmQueryMapper.selectDeptNamesByUserId(user.getId());
                if (CollUtil.isNotEmpty(deptNames)) {
                    deptName = deptNames.stream()
                            .filter(CharSequenceUtil::isNotBlank)
                            .distinct()
                            .collect(Collectors.joining("、"));
                }
            }
            if (CharSequenceUtil.isBlank(deptName) && user.getDeptId() != null) {
                com.shengyu.module.system.api.dept.dto.DeptRespDTO dept = bpmSystemUserHelper.getDept(user.getDeptId());
                if (dept != null && CharSequenceUtil.isNotBlank(dept.getName())) {
                    deptName = dept.getName();
                }
            }
            if (CharSequenceUtil.isNotBlank(deptName)) {
                content.setOperatorDeptName(deptName);
                changed = true;
            }
            return changed;
        } catch (Exception e) {
            log.warn("[BpmTaskListener] fillOperatorProfile failed, creator={}: {}", creator.getCreateId(), e.getMessage());
            return false;
        }
    }

    private boolean handleCreateEvent(BpmTask bpmTask, List<BpmTaskActor> taskActors, NodeModel nodeModel,
                                      BpmCreator taskCreator, boolean isMonitor) {
        if (bpmTask == null || CollUtil.isEmpty(taskActors)) {
            return true;
        }
        Long lastApprovalId = BpmHelper.getLastApprovalId();
        if (lastApprovalId != null) {
            try {
                BpmProcessApproval prev = bpmProcessApprovalService.getById(lastApprovalId);
                if (prev != null && Objects.equals(prev.getInstanceId(), bpmTask.getInstanceId())) {
                    com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO fc = prev.getContent();
                    if (fc == null) {
                        fc = new com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO();
                    }
                    List<com.shengyu.framework.bpm.common.dto.NodeAssignee> existing = fc.getReceivers() != null
                            ? new java.util.ArrayList<>(fc.getReceivers()) : new java.util.ArrayList<>();
                    java.util.Set<String> seenIds = existing.stream()
                            .map(com.shengyu.framework.bpm.common.dto.NodeAssignee::getId)
                            .filter(Objects::nonNull)
                            .collect(Collectors.toSet());
                    for (BpmTaskActor actor : taskActors) {
                        if (actor.getActorId() != null && seenIds.add(actor.getActorId())) {
                            com.shengyu.framework.bpm.common.dto.NodeAssignee na = new com.shengyu.framework.bpm.common.dto.NodeAssignee();
                            na.setId(actor.getActorId());
                            na.setName(actor.getActorName());
                            na.setTenantId(actor.getTenantId() != null ? String.valueOf(actor.getTenantId()) : null);
                            existing.add(na);
                        }
                    }
                    fc.setReceivers(existing);
                    prev.setContent(fc);
                    bpmProcessApprovalService.updateById(prev);
                }
            } catch (Exception e) {
                log.debug("[BpmTaskListener] 回填前驱审批记录接收人失败, lastApprovalId={}", lastApprovalId, e);
            }
        }
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(bpmTask.getInstanceId());
        if (hisInstance == null) {
            return true;
        }
        // 处理自动转办（代理）配置：代理针对“人”生效，不再限定节点类型（原实现只在“指定成员”节点生效，
        // 角色/部门/矩阵/自选等节点配置的代理全部静默不生效）。
        for (BpmTaskActor actor : taskActors) {
            if (!Objects.equals(ActorType.user.getValue(), actor.getActorType())) {
                continue;
            }
            com.shengyu.framework.bpm.core.entity.BpmExtInstance extInst =
                    bpmExtInstanceMapper != null ? bpmExtInstanceMapper.selectById(bpmTask.getInstanceId()) : null;
            Long processId = extInst != null ? extInst.getProcessId() : null;
            TaskTransferVO transfer = bpmTransferConfigureService.getTaskTransfer(actor.getActorId(), processId);
            if (transfer != null && CharSequenceUtil.isNotBlank(transfer.getId())) {
                BpmCreator fromCreator = BpmCreator.of(bpmTask.getTenantId(), actor.getActorId(), actor.getActorName());
                BpmCreator target = BpmCreator.of(bpmTask.getTenantId(), transfer.getId(), transfer.getUsername());
                bpmEngine.taskService().transferTask(bpmTask.getId(), fromCreator, target, true);
                // 同一任务只转交一次：会签多处理人场景避免循环内重复 transferTask 造成多次转交/覆盖
                break;
            }
        }
        return true;
    }

    private NodeModel getNodeModel(BpmTask bpmTask, NodeModel nodeModel) {
        if (nodeModel == null && bpmTask != null) {
            ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
            BpmAssert.isEmpty(processModel, "流程模型节点查询异常");
            return processModel.getNode(bpmTask.getTaskKey());
        }
        return nodeModel;
    }
}
