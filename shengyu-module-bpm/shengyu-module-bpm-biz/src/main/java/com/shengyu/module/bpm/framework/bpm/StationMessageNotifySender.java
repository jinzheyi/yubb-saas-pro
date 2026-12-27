package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.notify.BpmNotifyMessage;
import com.shengyu.framework.bpm.core.notify.BpmNotifySender;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.HashSet;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 待办任务站内信通知渠道：实现 core 的 {@link BpmNotifySender} SPI。
 *
 * <p>引擎在产生待办任务时自动调用；其它渠道（邮件、短信、IM 等）可按同样方式实现 SPI 注册，
 * 渠道选择由业务系统决定，引擎不感知。</p>
 */
@Slf4j
@Component
public class StationMessageNotifySender implements BpmNotifySender {

    /** 新待办任务站内信模板编码 */
    public static final String TEMPLATE_TASK_CREATED = "bpm-task-created";

    @Resource
    private NotifyMessageSendApi notifyMessageSendApi;
    @Resource
    private BpmExtInstanceMapper bpmExtInstanceMapper;
    @Autowired(required = false)
    private BpmEngine bpmEngine;
    @Autowired(required = false)
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Override
    public void send(BpmNotifyMessage message) {
        if (message == null || CollUtil.isEmpty(message.getAssigneeIds()) || notifyMessageSendApi == null) {
            return;
        }
        String processName = resolveProcessName(message.getInstanceId());
        String startUserName = CharSequenceUtil.isNotBlank(message.getStartUserName())
                ? message.getStartUserName() : "未知用户";
        Set<Long> targetUserIds = resolveTargetUserIds(message);
        for (Long targetUserId : targetUserIds) {
            try {
                NotifySendSingleToUserReqDTO reqDTO = new NotifySendSingleToUserReqDTO();
                reqDTO.setUserId(targetUserId);
                reqDTO.setTemplateCode(TEMPLATE_TASK_CREATED);
                Map<String, Object> params = new HashMap<>();
                params.put("processName", processName);
                params.put("nodeName", message.getTaskName() == null ? "审批节点" : message.getTaskName());
                params.put("startUserName", startUserName);
                reqDTO.setTemplateParams(params);
                notifyMessageSendApi.sendSingleMessageToAdmin(reqDTO);
            } catch (Exception e) {
                log.warn("[send] 发送待办站内信失败, instanceId={}, userId={}", message.getInstanceId(), targetUserId, e);
            }
        }
    }

    private Set<Long> resolveTargetUserIds(BpmNotifyMessage message) {
        if (message.getTaskId() != null && bpmEngine != null && bpmSystemUserHelper != null) {
            try {
                List<BpmTaskActor> actors = bpmEngine.queryService().getTaskActorsByTaskId(message.getTaskId());
                if (CollUtil.isNotEmpty(actors)) {
                    Set<Long> resolved = bpmSystemUserHelper.resolveTaskActorUserIds(actors);
                    if (CollUtil.isNotEmpty(resolved)) {
                        return resolved;
                    }
                }
            } catch (Exception ignore) {
            }
        }
        Set<Long> result = new HashSet<>();
        for (String actorId : message.getAssigneeIds()) {
            Long uid = parseUserId(actorId);
            if (uid != null && uid > 0) {
                result.add(uid);
            }
        }
        return result;
    }

    private String resolveProcessName(Long instanceId) {
        if (instanceId == null) {
            return "审批流程";
        }
        try {
            BpmExtInstance extInstance = bpmExtInstanceMapper.selectById(instanceId);
            if (extInstance != null && CharSequenceUtil.isNotBlank(extInstance.getProcessName())) {
                return extInstance.getProcessName();
            }
        } catch (Exception e) {
            log.warn("[resolveProcessName] 查询流程名称失败, instanceId={}", instanceId, e);
        }
        return "审批流程#" + instanceId;
    }

    private Long parseUserId(String actorId) {
        if (CharSequenceUtil.isBlank(actorId)) {
            return null;
        }
        try {
            return Long.parseLong(actorId.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
