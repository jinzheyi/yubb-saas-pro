package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.map.MapUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.BooleanUtil;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.enums.NodeSetType;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskEventType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.FlowTypeConverter;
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
public class FlowTaskListener implements TaskListener {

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

    @Override
    public boolean notify(TaskEventType eventType, Supplier<BpmTask> supplier, List<BpmTaskActor> taskActors,
                          NodeModel nodeModel, BpmCreator bpmCreator, boolean isMonitor) {
        log.debug("[FlowTaskListener] 任务事件: {}", eventType);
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
        BpmProcessApproval approval = new BpmProcessApproval();
        if (bpmTask != null) {
            approval.setInstanceId(bpmTask.getInstanceId());
            approval.setTenantId(bpmTask.getTenantId());
            approval.setTaskId(bpmTask.getId());
            if (eventType == TaskEventType.routeJump && nodeModel != null) {
                approval.setTaskName(bpmTask.getTaskName() + " -> 路由-> " + nodeModel.getNodeName());
            } else {
                approval.setTaskName(bpmTask.getTaskName());
            }
            PerformType performType = PerformType.get(bpmTask.getPerformType());
            if (performType == PerformType.start && eventType == TaskEventType.start) {
                approval.setType(1);
            } else {
                NodeModel currentNodeModel = getNodeModel(bpmTask, nodeModel);
                boolean saveContent = false;
                ApprovalContent content = new ApprovalContent();
                ApprovalContent opinion = FlowHelper.getProcessApprovalOpinion();
                if (Objects.nonNull(opinion)) {
                    FlowHelper.removeProcessApprovalOpinion();
                    if (CharSequenceUtil.isNotBlank(opinion.getOpinion())) {
                        content.setOpinion(opinion.getOpinion());
                    }
                    if (CollUtil.isNotEmpty(opinion.getFileArgs())) {
                        content.setFileArgs(opinion.getFileArgs());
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
                    }
                    saveContent = true;
                } else if (TaskEventType.createCc.eq(eventType) || TaskEventType.createCirculate.eq(eventType)) {
                    if (CollUtil.isNotEmpty(taskActors)) {
                        List<NodeAssignee> nodeAssigneeList = taskActors.stream().map(NodeAssignee::of).collect(Collectors.toList());
                        content.setNodeUserList(nodeAssigneeList);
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
                }
                String callProcess = currentNodeModel != null ? currentNodeModel.getCallProcess() : null;
                if (StringUtils.hasLength(callProcess)) {
                    content.setCallProcess(callProcess);
                    saveContent = true;
                }
                if (saveContent) {
                    approval.setContent(FlowTypeConverter.toFlowApprovalContent(content));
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
            approval.setType(getType(eventType));
        }
        return bpmProcessApprovalService.save(approval);
    }

    private boolean handleCreateEvent(BpmTask bpmTask, List<BpmTaskActor> taskActors, NodeModel nodeModel,
                                      BpmCreator taskCreator, boolean isMonitor) {
        if (bpmTask == null || CollUtil.isEmpty(taskActors)) {
            return true;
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

    private int getType(TaskEventType eventType) {
        int type = 3;
        if (eventType == TaskEventType.start) {
            type = 1;
        } else if (eventType == TaskEventType.cc) {
            type = 2;
        } else if (eventType == TaskEventType.createCc) {
            type = 501;
        } else if (eventType == TaskEventType.reject) {
            type = 4;
        } else if (eventType == TaskEventType.claimRole) {
            type = 5;
        } else if (eventType == TaskEventType.claimDepartment) {
            type = 502;
        } else if (eventType == TaskEventType.jump) {
            type = 8;
        } else if (eventType == TaskEventType.routeJump) {
            type = 503;
        } else if (eventType == TaskEventType.rejectJump) {
            type = 504;
        } else if (eventType == TaskEventType.reApproveJump) {
            type = 505;
        } else if (eventType == TaskEventType.transfer) {
            type = 6;
        } else if (eventType == TaskEventType.delegate) {
            type = 7;
        } else if (eventType == TaskEventType.reclaim) {
            type = 9;
        } else if (eventType == TaskEventType.resume) {
            type = 10;
        } else if (eventType == TaskEventType.revoke) {
            type = 15;
        } else if (eventType == TaskEventType.withdraw) {
            type = 506;
        } else if (eventType == TaskEventType.terminate) {
            type = 16;
        } else if (eventType == TaskEventType.timeout) {
            type = 17;
        } else if (eventType == TaskEventType.delegateResolve) {
            type = 18;
        } else if (eventType == TaskEventType.autoJump) {
            type = 19;
        } else if (eventType == TaskEventType.autoComplete) {
            type = 20;
        } else if (eventType == TaskEventType.autoReject) {
            type = 21;
        } else if (eventType == TaskEventType.callProcess) {
            type = 22;
        } else if (eventType == TaskEventType.trigger) {
            type = 23;
        } else if (eventType == TaskEventType.circulate) {
            type = TaskType.circulate.getValue();
        } else if (eventType == TaskEventType.createCirculate) {
            type = 507;
        }
        return type;
    }
}
