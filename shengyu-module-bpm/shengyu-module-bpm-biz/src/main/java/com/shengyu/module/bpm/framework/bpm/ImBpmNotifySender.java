package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.json.JSONArray;
import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import com.baomidou.dynamic.datasource.toolkit.DynamicDataSourceContextHolder;
import com.shengyu.framework.bpm.common.enums.TaskEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.notify.BpmNotifyMessage;
import com.shengyu.framework.bpm.core.notify.BpmNotifySender;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo;
import com.shengyu.module.bpm.service.IBpmInstanceExtInfoService;
import com.shengyu.module.system.api.im.ImServiceAccountApi;
import com.shengyu.module.system.api.im.dto.ImBpmCardPushReqDTO;
import com.shengyu.module.system.api.im.dto.ImBpmCardStateUpdateReqDTO;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.CompletableFuture;

/**
 * IM「办公助手 / 审批通知」服务号 BPM 通知渠道：实现 shengyu-core 的 {@link BpmNotifySender} SPI。
 *
 * <p>所有 IM 卡片推送与卡片状态原位刷新严格注册在 {@link TransactionSynchronization#afterCommit()} 之后异步执行，
 * 确保 BPM 审批事务回滚时绝不产生幽灵审批卡片，且 IM 推送异常绝不影响主审批事务。</p>
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class ImBpmNotifySender implements BpmNotifySender {

    private static final DateTimeFormatter TIME_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");
    private static final DateTimeFormatter SUBMIT_TIME_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    @Autowired(required = false)
    private ImServiceAccountApi imServiceAccountApi;
    @Resource
    private BpmExtInstanceMapper bpmExtInstanceMapper;
    @Autowired(required = false)
    private IBpmInstanceExtInfoService bpmInstanceExtInfoService;
    @Autowired(required = false)
    private BpmEngine bpmEngine;
    @Autowired(required = false)
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Override
    public void send(BpmNotifyMessage message) {
        if (imServiceAccountApi == null || message == null || CollUtil.isEmpty(message.getAssigneeIds())) {
            return;
        }
        Long tenantId = message.getTenantId() != null ? message.getTenantId() : TenantContextHolder.getTenantId();
        List<Long> targetUserIds = resolveTargetUserIds(message.getTaskId(), message.getAssigneeIds());
        if (targetUserIds.isEmpty()) {
            return;
        }
        // 在事务内预先读取轻量上下文，避免 afterCommit 异步线程查不到未提交数据
        BpmExtInstance ext = message.getInstanceId() != null
                ? bpmExtInstanceMapper.selectById(message.getInstanceId()) : null;
        BpmHisInstance his = (bpmEngine != null && message.getInstanceId() != null)
                ? bpmEngine.queryService().getHistInstance(message.getInstanceId()) : null;

        String processName = resolveProcessName(ext, message.getInstanceId());
        Map<String, Object> variables = parseVariables(his);
        String title = resolveTitle(message.getInstanceId(), variables, processName);
        // 优先使用流程实例主表记录的真实发起人（sy_bpm_his_instance.create_by），
        // 避免任务创建事件中上游节点操作人覆盖“发起人”展示文案。
        String applicantName = (his != null && CharSequenceUtil.isNotBlank(his.getCreateBy()))
                ? his.getCreateBy()
                : (CharSequenceUtil.isNotBlank(message.getStartUserName()) ? message.getStartUserName() : "申请人");
        String nodeName = CharSequenceUtil.isNotBlank(message.getTaskName()) ? message.getTaskName() : "审批节点";
        boolean urgent = isUrgent(variables);
        boolean hasRequiredSubForm = checkHasRequiredSubForm(message.getInstanceId(), message.getTaskKey());
        boolean hasRequiredEditableField = checkHasRequiredEditableField(message.getInstanceId(), message.getTaskKey());
        boolean allowQuickApprove = checkAllowQuickApprove(message.getInstanceId(), message.getTaskKey(),
                hasRequiredSubForm, hasRequiredEditableField);
        List<Map<String, String>> summaryFields = extractSummaryFields(variables, his);

        ImBpmCardPushReqDTO reqDTO = ImBpmCardPushReqDTO.builder()
                .targetUserIds(targetUserIds)
                .cardType("BPM_APPROVAL_CARD")
                .instanceId(message.getInstanceId())
                .taskId(message.getTaskId())
                .processName(processName)
                .title(title)
                .applicantName(applicantName)
                .nodeName(nodeName)
                .urgent(urgent)
                .fields(summaryFields)
                .cardState("PENDING")
                .cardStateText("待审批")
                .allowQuickApprove(allowQuickApprove)
                .hasRequiredSubForm(hasRequiredSubForm)
                .hasRequiredEditableField(hasRequiredEditableField)
                .summaryPreview("[待审批] " + title)
                .build();

        runAfterCommitAsync(tenantId, () -> imServiceAccountApi.pushBpmCard(reqDTO));
    }

    /**
     * 处理 BPM 任务生命周期事件（同意/驳回/拒绝/撤销/转办/退回/抄送/减签等）：
     * 1. 原位刷新原待办卡片状态（rev + 1）并扣减办理人 workbenchTodo 角标；
     * 2. 向抄送人或发起人推送结果通知卡片。
     */
    public void onTaskLifecycleEvent(TaskEventType eventType, BpmTask bpmTask,
                                     List<BpmTaskActor> taskActors, BpmCreator creator) {
        if (imServiceAccountApi == null || eventType == null || bpmTask == null) {
            return;
        }
        Long tenantId = bpmTask.getTenantId() != null ? bpmTask.getTenantId() : TenantContextHolder.getTenantId();
        Long instanceId = bpmTask.getInstanceId();
        Long taskId = bpmTask.getId();
        Long actorUserId = creator != null ? parseUserId(creator.getCreateId()) : null;
        String actorName = creator != null ? CharSequenceUtil.nullToEmpty(creator.getCreateBy()) : "";
        String nowStr = LocalDateTime.now().format(TIME_FMT);

        BpmExtInstance ext = instanceId != null ? bpmExtInstanceMapper.selectById(instanceId) : null;
        BpmHisInstance his = (bpmEngine != null && instanceId != null)
                ? bpmEngine.queryService().getHistInstance(instanceId) : null;
        String processName = resolveProcessName(ext, instanceId);
        Map<String, Object> variables = parseVariables(his);
        String title = resolveTitle(instanceId, variables, processName);

        // 1. 抄送事件 -> 推送抄送通知卡片
        if (eventType == TaskEventType.createCc || eventType == TaskEventType.cc) {
            List<Long> ccUserIds = resolveActorListUserIds(taskActors);
            if (!ccUserIds.isEmpty()) {
                ImBpmCardPushReqDTO ccCard = ImBpmCardPushReqDTO.builder()
                        .targetUserIds(ccUserIds)
                        .cardType("BPM_NOTICE_CARD")
                        .instanceId(instanceId)
                        .taskId(taskId)
                        .processName(processName)
                        .title(title)
                        .applicantName(his != null ? CharSequenceUtil.nullToEmpty(his.getCreateBy()) : actorName)
                        .nodeName(bpmTask.getTaskName())
                        .urgent(isUrgent(variables))
                        .fields(extractSummaryFields(variables, his))
                        .cardState("CC")
                        .cardStateText("抄送通知")
                        .allowQuickApprove(false)
                        .summaryPreview("[抄送] " + title)
                        .remark("您收到一条审批抄送，请知悉")
                        .build();
                runAfterCommitAsync(tenantId, () -> imServiceAccountApi.pushBpmCard(ccCard));
            }
            return;
        }

        // 2. 减签事件 -> 仅刷新被移除人员的角标与卡片状态
        if (eventType == TaskEventType.removeTaskActor) {
            List<Long> removedUsers = resolveActorListUserIds(taskActors);
            if (!removedUsers.isEmpty()) {
                runAfterCommitAsync(tenantId, () -> imServiceAccountApi.pushWorkbenchBadge(removedUsers));
            }
            return;
        }

        // 3. 任务完结/驳回/拒绝/撤销/转办/跳转 -> 原位刷新原待办卡片状态
        String stateCode = null;
        String stateText = null;
        boolean notifyApplicant = false;
        String noticeRemark = null;

        if (eventType == TaskEventType.complete || eventType == TaskEventType.autoComplete) {
            stateCode = "APPROVED";
            stateText = "已同意";
            notifyApplicant = true;
            noticeRemark = actorName + " 已同意「" + CharSequenceUtil.blankToDefault(bpmTask.getTaskName(), "审批节点") + "」";
        } else if (eventType == TaskEventType.reject || eventType == TaskEventType.autoReject) {
            stateCode = "REJECTED";
            stateText = "已驳回";
            notifyApplicant = true;
            noticeRemark = actorName + " 已驳回您的审批申请";
        } else if (eventType == TaskEventType.terminate) {
            stateCode = "REFUSED";
            stateText = "已拒绝";
            notifyApplicant = true;
            noticeRemark = actorName + " 已拒绝并终止了该审批";
        } else if (eventType == TaskEventType.revoke || eventType == TaskEventType.withdraw) {
            stateCode = "REVOKED";
            stateText = "已撤销";
        } else if (eventType == TaskEventType.reclaim) {
            stateCode = "REVOKED";
            stateText = "已收回";
        } else if (eventType == TaskEventType.transfer || eventType == TaskEventType.delegate) {
            stateCode = "TRANSFERRED";
            stateText = eventType == TaskEventType.delegate ? "已委派" : "已转办";
        } else if (eventType == TaskEventType.delegateResolve) {
            stateCode = "APPROVED";
            stateText = "已处理";
        } else if (eventType == TaskEventType.jump || eventType == TaskEventType.rejectJump
                || eventType == TaskEventType.routeJump || eventType == TaskEventType.autoJump) {
            stateCode = "JUMPED";
            stateText = "已退回";
            notifyApplicant = true;
            noticeRemark = actorName + " 已将审批退回至指定节点";
        }

        if (stateCode == null) {
            return;
        }

        // 转办 / 委派 / 委派归还场景：需要同步向新接收人下发待办审批卡片与工作台实时角标
        ImBpmCardPushReqDTO newAssigneeCard = null;
        if (eventType == TaskEventType.transfer || eventType == TaskEventType.delegate
                || eventType == TaskEventType.delegateResolve) {
            List<Long> nextTargets = resolveCurrentTaskUserIds(taskId, taskActors, actorUserId);
            if (!nextTargets.isEmpty()) {
                boolean hasRequiredSubForm = checkHasRequiredSubForm(instanceId, bpmTask.getTaskKey());
                String actionDesc = eventType == TaskEventType.delegate
                        ? (actorName + " 委派给您审批")
                        : (eventType == TaskEventType.delegateResolve
                        ? (actorName + " 已完成委派处理，请继续审批")
                        : (actorName + " 转办给您审批"));
                boolean hasRequiredEditableField = checkHasRequiredEditableField(instanceId, bpmTask.getTaskKey());
                boolean allowQuickApprove = checkAllowQuickApprove(instanceId, bpmTask.getTaskKey(),
                        hasRequiredSubForm, hasRequiredEditableField);
                newAssigneeCard = ImBpmCardPushReqDTO.builder()
                        .targetUserIds(nextTargets)
                        .cardType("BPM_APPROVAL_CARD")
                        .instanceId(instanceId)
                        .taskId(taskId)
                        .processName(processName)
                        .title(title)
                        .applicantName(his != null && CharSequenceUtil.isNotBlank(his.getCreateBy()) ? his.getCreateBy() : "申请人")
                        .nodeName(CharSequenceUtil.blankToDefault(bpmTask.getTaskName(), "审批节点"))
                        .urgent(isUrgent(variables))
                        .fields(extractSummaryFields(variables, his))
                        .cardState("PENDING")
                        .cardStateText("待审批")
                        .allowQuickApprove(allowQuickApprove)
                        .hasRequiredSubForm(hasRequiredSubForm)
                        .hasRequiredEditableField(hasRequiredEditableField)
                        .summaryPreview("[待审批] " + title)
                        .remark(actionDesc)
                        .build();
            }
        }

        ImBpmCardStateUpdateReqDTO updateReq = ImBpmCardStateUpdateReqDTO.builder()
                .taskId(eventType == TaskEventType.revoke ? null : taskId)
                .instanceId(instanceId)
                .actorUserId(actorUserId)
                .processedBy(actorName)
                .processedTime(nowStr)
                .cardState(stateCode)
                .cardStateText(stateText)
                .build();

        Long applicantId = his != null ? parseUserId(his.getCreateId()) : null;
        ImBpmCardPushReqDTO applicantNotice = (notifyApplicant && applicantId != null && !applicantId.equals(actorUserId))
                ? ImBpmCardPushReqDTO.builder()
                .targetUserIds(Collections.singletonList(applicantId))
                .cardType("BPM_NOTICE_CARD")
                .instanceId(instanceId)
                .taskId(taskId)
                .processName(processName)
                .title(title)
                .applicantName(his.getCreateBy())
                .nodeName(bpmTask.getTaskName())
                .urgent(false)
                .fields(extractSummaryFields(variables, his))
                .cardState(stateCode)
                .cardStateText(stateText)
                .allowQuickApprove(false)
                .summaryPreview("[" + stateText + "] " + title)
                .remark(noticeRemark)
                .build()
                : null;

        final ImBpmCardPushReqDTO finalNewAssigneeCard = newAssigneeCard;
        runAfterCommitAsync(tenantId, () -> {
            imServiceAccountApi.updateBpmCardState(updateReq);
            if (applicantNotice != null) {
                imServiceAccountApi.pushBpmCard(applicantNotice);
            }
            if (finalNewAssigneeCard != null) {
                imServiceAccountApi.pushBpmCard(finalNewAssigneeCard);
            }
        });
    }

    /**
     * 人工催办：向当前审批人下发加急催办卡片
     */
    public void sendUrgeCard(Long instanceId, List<Long> approverUserIds, String urgerName) {
        if (imServiceAccountApi == null || instanceId == null || CollUtil.isEmpty(approverUserIds)) {
            return;
        }
        Long tenantId = TenantContextHolder.getTenantId();
        BpmExtInstance ext = bpmExtInstanceMapper.selectById(instanceId);
        BpmHisInstance his = bpmEngine != null ? bpmEngine.queryService().getHistInstance(instanceId) : null;
        String processName = resolveProcessName(ext, instanceId);
        Map<String, Object> variables = parseVariables(his);
        String title = resolveTitle(instanceId, variables, processName);

        ImBpmCardPushReqDTO urgeCard = ImBpmCardPushReqDTO.builder()
                .targetUserIds(approverUserIds)
                .cardType("BPM_NOTICE_CARD")
                .instanceId(instanceId)
                .processName(processName)
                .title(title)
                .applicantName(his != null ? CharSequenceUtil.nullToEmpty(his.getCreateBy()) : urgerName)
                .urgent(true)
                .fields(extractSummaryFields(variables, his))
                .cardState("URGE")
                .cardStateText("催办提醒")
                .allowQuickApprove(false)
                .summaryPreview("[催办] " + title)
                .remark((CharSequenceUtil.isNotBlank(urgerName) ? urgerName : "发起人") + " 催办了该审批，请尽快处理")
                .build();

        runAfterCommitAsync(tenantId, () -> imServiceAccountApi.pushBpmCard(urgeCard));
    }

    private void runAfterCommitAsync(Long tenantId, Runnable task) {
        // 捕获当前线程的动态多租户数据源键（如 ds_vip_master），避免异步线程回退到默认 master 库
        final String dsKey = DynamicDataSourceContextHolder.peek();
        Runnable execute = () -> CompletableFuture.runAsync(() -> {
            boolean pushed = false;
            try {
                if (CharSequenceUtil.isNotBlank(dsKey)) {
                    DynamicDataSourceContextHolder.push(dsKey);
                    pushed = true;
                }
                if (tenantId != null) {
                    TenantUtils.execute(tenantId, task);
                } else {
                    task.run();
                }
            } catch (Exception e) {
                log.warn("[ImBpmNotifySender] 异步推送办公助手失败, tenantId={}, dsKey={}", tenantId, dsKey, e);
            } finally {
                if (pushed) {
                    DynamicDataSourceContextHolder.poll();
                }
            }
        });

        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    execute.run();
                }
            });
        } else {
            execute.run();
        }
    }

    private boolean checkHasRequiredSubForm(Long instanceId, String taskKey) {
        if (bpmEngine == null || instanceId == null || CharSequenceUtil.isBlank(taskKey)) {
            return false;
        }
        try {
            ProcessModel model = bpmEngine.runtimeService().getProcessModelByInstanceId(instanceId);
            if (model == null) {
                return false;
            }
            NodeModel node = model.getNode(taskKey);
            if (node == null || node.getExtendConfig() == null) {
                return false;
            }
            Object rawSub = node.getExtendConfig().get("subFormConfigs");
            if (rawSub == null) {
                return false;
            }
            String json = rawSub instanceof String s ? s : JSONUtil.toJsonStr(rawSub);
            if (json.trim().startsWith("[")) {
                JSONArray arr = JSONUtil.parseArray(json);
                for (int i = 0; i < arr.size(); i++) {
                    JSONObject item = arr.getJSONObject(i);
                    if (item != null && (Boolean.TRUE.equals(item.getBool("requiredOnAgree"))
                            || Boolean.TRUE.equals(item.getBool("required")))) {
                        return true;
                    }
                }
            } else if (json.trim().startsWith("{")) {
                JSONObject item = JSONUtil.parseObj(json);
                return Boolean.TRUE.equals(item.getBool("requiredOnAgree"))
                        || Boolean.TRUE.equals(item.getBool("required"));
            }
        } catch (Exception ignore) {
        }
        return false;
    }

    /**
     * 检查当前节点是否配置了必填的可编辑表单字段（opera='1' 且 required=true）。
     */
    private boolean checkHasRequiredEditableField(Long instanceId, String taskKey) {
        if (bpmEngine == null || instanceId == null || CharSequenceUtil.isBlank(taskKey)) {
            return false;
        }
        try {
            ProcessModel model = bpmEngine.runtimeService().getProcessModelByInstanceId(instanceId);
            NodeModel node = model != null ? model.getNode(taskKey) : null;
            if (node == null || node.getExtendConfig() == null) {
                return false;
            }
            Object formConfig = node.getExtendConfig().get("formConfig");
            if (formConfig instanceof List<?> list) {
                for (Object item : list) {
                    if (item instanceof Map<?, ?> m
                            && "1".equals(String.valueOf(m.get("opera")))
                            && (Boolean.TRUE.equals(m.get("required"))
                            || "true".equalsIgnoreCase(String.valueOf(m.get("required"))))) {
                        return true;
                    }
                }
            }
        } catch (Exception ignore) {
        }
        return false;
    }

    /**
     * 综合判定当前待办节点是否允许在 IM 卡片内快捷同意/拒绝：
     * 存在必填子表单、必填可编辑字段、强制手写签章、下一节点需自选审批人、或未开启拒绝权限时，
     * 均关闭卡片快捷按钮，引导用户进入审批详情页完成完整校验。
     */
    private boolean checkAllowQuickApprove(Long instanceId, String taskKey,
                                           boolean hasRequiredSubForm,
                                           boolean hasRequiredEditableField) {
        if (hasRequiredSubForm || hasRequiredEditableField) {
            return false;
        }
        if (bpmEngine == null || instanceId == null || CharSequenceUtil.isBlank(taskKey)) {
            return true;
        }
        try {
            ProcessModel model = bpmEngine.runtimeService().getProcessModelByInstanceId(instanceId);
            NodeModel node = model != null ? model.getNode(taskKey) : null;
            if (node == null) {
                return true;
            }
            // 1. 强制电子签章不允许卡片快捷跳过
            if (node.getExtendConfig() != null) {
                Object sigMode = node.getExtendConfig().get("signatureMode");
                if (sigMode != null && "required".equalsIgnoreCase(String.valueOf(sigMode).trim())) {
                    return false;
                }
            }
            // 2. 卡片同时提供快捷同意/拒绝，若当前节点未开启允许拒绝则不开放快捷操作
            if (Boolean.FALSE.equals(node.getAllowRefuse())) {
                return false;
            }
            // 3. 若下一节点为“发起人/上一节点自选审批人(setType=4)”，需进详情页选人
            NodeModel next = node.getChildNode();
            if (next != null && Integer.valueOf(4).equals(next.getSetType())) {
                return false;
            }
        } catch (Exception ignore) {
        }
        return true;
    }

    private Map<String, Object> parseVariables(BpmHisInstance his) {
        if (his == null || CharSequenceUtil.isBlank(his.getVariable())) {
            return Collections.emptyMap();
        }
        try {
            JSONObject obj = JSONUtil.parseObj(his.getVariable());
            return obj != null ? obj : Collections.emptyMap();
        } catch (Exception ignore) {
            return Collections.emptyMap();
        }
    }

    private boolean isUrgent(Map<String, Object> variables) {
        Object val = variables.get("urgent");
        if (val instanceof Boolean b) {
            return b;
        }
        return "true".equalsIgnoreCase(String.valueOf(val)) || "1".equals(String.valueOf(val));
    }

    private List<Map<String, String>> extractSummaryFields(Map<String, Object> variables, BpmHisInstance his) {
        List<Map<String, String>> fields = new ArrayList<>();
        if (his != null && his.getCreateTime() != null) {
            fields.add(kv("提交时间", formatSubmitTime(his.getCreateTime())));
        }
        if (variables != null && !variables.isEmpty()) {
            try {
                Map<String, Object> source = variables;
                Object nested = variables.get("formData");
                if (nested instanceof Map<?, ?> m) {
                    Map<String, Object> converted = new LinkedHashMap<>();
                    m.forEach((k, v) -> converted.put(String.valueOf(k), v));
                    source = converted;
                }
                for (Map.Entry<String, Object> entry : source.entrySet()) {
                    if (fields.size() >= 4) {
                        break;
                    }
                    String key = entry.getKey();
                    if (key == null || key.startsWith("_") || "title".equals(key) || "urgent".equals(key)
                            || "processForm".equals(key) || "assigneeMap".equals(key)) {
                        continue;
                    }
                    Object val = entry.getValue();
                    if (val == null || val instanceof Map<?, ?> || val instanceof Collection<?>) {
                        continue;
                    }
                    String text = String.valueOf(val).trim();
                    if (text.isEmpty() || text.length() > 80) {
                        continue;
                    }
                    fields.add(kv(key, text));
                }
            } catch (Exception ignore) {
            }
        }
        return fields;
    }

    private String formatSubmitTime(Object raw) {
        if (raw instanceof LocalDateTime ldt) {
            return ldt.format(SUBMIT_TIME_FMT);
        }
        if (raw instanceof java.util.Date d) {
            return LocalDateTime.ofInstant(d.toInstant(), java.time.ZoneId.systemDefault()).format(SUBMIT_TIME_FMT);
        }
        return String.valueOf(raw).replace('T', ' ');
    }

    private Map<String, String> kv(String label, String value) {
        Map<String, String> map = new LinkedHashMap<>();
        map.put("label", label);
        map.put("value", value);
        return map;
    }

    private String resolveProcessName(BpmExtInstance ext, Long instanceId) {
        if (ext != null && CharSequenceUtil.isNotBlank(ext.getProcessName())) {
            return ext.getProcessName();
        }
        return instanceId != null ? "审批流程#" + instanceId : "审批流程";
    }

    private String resolveTitle(Long instanceId, Map<String, Object> variables, String fallbackProcessName) {
        if (instanceId != null && bpmInstanceExtInfoService != null) {
            try {
                BpmInstanceExtInfo extInfo = bpmInstanceExtInfoService.getByInstanceId(instanceId);
                if (extInfo != null && CharSequenceUtil.isNotBlank(extInfo.getTitle())) {
                    return extInfo.getTitle().trim();
                }
            } catch (Exception ignore) {
            }
        }
        Object titleVal = variables != null ? variables.get("title") : null;
        if (titleVal != null && CharSequenceUtil.isNotBlank(String.valueOf(titleVal))) {
            return String.valueOf(titleVal).trim();
        }
        return fallbackProcessName;
    }

    /**
     * 展开任务参与者（支持指定成员 / 指定角色 / 指定部门 / 候选人 / 会签 / 或签）为真实用户ID列表
     */
    private List<Long> resolveTargetUserIds(Long taskId, List<String> fallbackActorIds) {
        if (taskId != null && bpmEngine != null && bpmSystemUserHelper != null) {
            try {
                List<BpmTaskActor> actors = bpmEngine.queryService().getTaskActorsByTaskId(taskId);
                if (CollUtil.isNotEmpty(actors)) {
                    Set<Long> resolved = bpmSystemUserHelper.resolveTaskActorUserIds(actors);
                    if (CollUtil.isNotEmpty(resolved)) {
                        return new ArrayList<>(resolved);
                    }
                }
            } catch (Exception e) {
                log.debug("[ImBpmNotifySender] 展开任务参与者失败，回退按ID解析, taskId={}", taskId, e);
            }
        }
        return parseUserIds(fallbackActorIds);
    }

    private List<Long> resolveActorListUserIds(List<BpmTaskActor> actors) {
        if (CollUtil.isEmpty(actors)) {
            return Collections.emptyList();
        }
        if (bpmSystemUserHelper != null) {
            try {
                Set<Long> resolved = bpmSystemUserHelper.resolveTaskActorUserIds(actors);
                if (CollUtil.isNotEmpty(resolved)) {
                    return new ArrayList<>(resolved);
                }
            } catch (Exception ignore) {
            }
        }
        Set<Long> result = new LinkedHashSet<>();
        for (BpmTaskActor a : actors) {
            Long uid = a != null ? parseUserId(a.getActorId()) : null;
            if (uid != null && uid > 0) {
                result.add(uid);
            }
        }
        return new ArrayList<>(result);
    }

    private List<Long> resolveCurrentTaskUserIds(Long taskId, List<BpmTaskActor> eventActors, Long excludeUserId) {
        List<Long> candidates = new ArrayList<>();
        if (taskId != null && bpmEngine != null && bpmSystemUserHelper != null) {
            try {
                List<BpmTaskActor> currentActors = bpmEngine.queryService().getTaskActorsByTaskId(taskId);
                if (CollUtil.isNotEmpty(currentActors)) {
                    candidates.addAll(bpmSystemUserHelper.resolveTaskActorUserIds(currentActors));
                }
            } catch (Exception ignore) {
            }
        }
        if (candidates.isEmpty() && CollUtil.isNotEmpty(eventActors)) {
            candidates.addAll(resolveActorListUserIds(eventActors));
        }
        Set<Long> filtered = new LinkedHashSet<>();
        for (Long uid : candidates) {
            if (uid != null && uid > 0 && !uid.equals(excludeUserId)) {
                filtered.add(uid);
            }
        }
        return new ArrayList<>(filtered);
    }

    private List<Long> parseUserIds(List<String> actorIds) {
        Set<Long> result = new LinkedHashSet<>();
        for (String id : actorIds) {
            Long parsed = parseUserId(id);
            if (parsed != null && parsed > 0) {
                result.add(parsed);
            }
        }
        return new ArrayList<>(result);
    }

    private Long parseUserId(String raw) {
        if (CharSequenceUtil.isBlank(raw)) {
            return null;
        }
        try {
            return Long.parseLong(raw.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

}
