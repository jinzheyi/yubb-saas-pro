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
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * 任务访问策略（对接 system-api 用户与部门）
 *
 * @author 圣钰科技
 */
@Component
public class FlowTaskAccessStrategy implements TaskAccessStrategy {

    @Resource
    private AdminUserApi adminUserApi;
    @Autowired(required = false)
    private BpmSystemUserHelper bpmSystemUserHelper;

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

        // 角色任务匹配
        boolean hasRoleActor = taskActors.stream().anyMatch(t -> Objects.equals(ActorType.role.getValue(), t.getActorType()));
        if (hasRoleActor && bpmSystemUserHelper != null) {
            List<Long> roleIds = bpmSystemUserHelper.getUserRoleIds(uid);
            if (roleIds != null && !roleIds.isEmpty()) {
                Set<String> roleIdStrs = roleIds.stream().filter(Objects::nonNull).map(String::valueOf).collect(Collectors.toSet());
                Optional<BpmTaskActor> roleMatch = taskActors.stream()
                        .filter(t -> Objects.equals(ActorType.role.getValue(), t.getActorType()) && roleIdStrs.contains(t.getActorId()))
                        .findFirst();
                if (roleMatch.isPresent()) {
                    return roleMatch.get();
                }
            }
        }

        // 部门任务匹配
        boolean hasDeptActor = taskActors.stream().anyMatch(t -> Objects.equals(ActorType.department.getValue(), t.getActorType()));
        if (hasDeptActor && adminUserApi != null) {
            AdminUserRespDTO user = adminUserApi.getUser(uid);
            if (user != null && user.getDeptId() != null) {
                String deptIdStr = String.valueOf(user.getDeptId());
                Optional<BpmTaskActor> deptMatch = taskActors.stream()
                        .filter(t -> Objects.equals(ActorType.department.getValue(), t.getActorType()) && Objects.equals(deptIdStr, t.getActorId()))
                        .findFirst();
                if (deptMatch.isPresent()) {
                    return deptMatch.get();
                }
            }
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
