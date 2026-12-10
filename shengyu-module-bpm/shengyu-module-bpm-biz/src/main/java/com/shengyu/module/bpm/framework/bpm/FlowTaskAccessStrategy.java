package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.extra.spring.SpringUtil;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.common.util.FlowObjectUtils;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.TaskAccessStrategy;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.Optional;

/**
 * 任务访问策略（对接 system-api 用户与部门）
 *
 * @author 圣钰科技
 */
@Component
public class FlowTaskAccessStrategy implements TaskAccessStrategy {

    @Resource
    private AdminUserApi adminUserApi;

    @Override
    public BpmTaskActor isAllowed(String userId, List<BpmTaskActor> taskActors, boolean isMonitor) {
        if (null == userId || FlowObjectUtils.isEmpty(taskActors)) {
            return null;
        }

        Optional<BpmTaskActor> ftaOpt = taskActors.stream().filter(t ->
                Objects.equals(ActorType.user.getValue(), t.getActorType()) && Objects.equals(t.getActorId(), userId)).findFirst();
        if (ftaOpt.isPresent()) {
            return ftaOpt.get();
        }

        BpmTaskActor firstActor = taskActors.get(0);
        Long uid = parseLong(userId);
        if (uid == null) {
            return isMonitor ? firstActor : null;
        }
        AdminUserRespDTO user = adminUserApi.getUser(uid);
        if (user == null) {
            return isMonitor ? firstActor : null;
        }

        BpmTaskActor matched = null;
        if (Objects.equals(firstActor.getActorType(), ActorType.department.getValue()) && user.getDeptId() != null) {
            matched = contains(taskActors, Collections.singletonList(String.valueOf(user.getDeptId())));
        }
        if (matched != null) {
            return matched;
        }
        return isMonitor ? firstActor : null;
    }

    private BpmTaskActor contains(List<BpmTaskActor> taskActors, List<String> ids) {
        if (ids == null || ids.isEmpty()) {
            return null;
        }
        return taskActors.stream().filter(t -> ids.contains(t.getActorId())).findFirst().orElse(null);
    }

    @Override
    public BpmTaskActor getAllowedBpmTaskActor(Long taskId, BpmCreator bpmCreator, List<BpmTaskActor> taskActors, boolean isMonitor) {
        Optional<BpmTaskActor> taskActorOpt = taskActors.stream()
                .filter(t -> Objects.equals(t.getActorId(), bpmCreator.getCreateId()))
                .findFirst();
        if (!taskActorOpt.isPresent() && isMonitor) {
            BpmEngine bpmEngine = SpringUtil.getBean(BpmEngine.class);
            List<BpmTaskActor> actors = bpmEngine.queryService().getTaskActorsByTaskId(taskId);
            if (FlowObjectUtils.isNotEmpty(actors)) {
                return actors.get(0);
            }
        }
        BpmAssert.isTrue(!taskActorOpt.isPresent(), "无该任务的操作权限");
        return taskActorOpt.get();
    }

    private Long parseLong(String val) {
        try {
            return Long.valueOf(val);
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
