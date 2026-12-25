package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.system.api.dept.DeptApi;
import com.shengyu.module.system.api.dept.dto.DeptRespDTO;
import com.shengyu.module.system.api.permission.PermissionApi;
import com.shengyu.module.system.api.permission.RoleApi;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * BPM 系统用户与组织架构查询适配器（统一封装 system-api 调用）
 *
 * @author 圣钰科技
 */
@Component
public class BpmSystemUserHelper {

    @Resource
    private AdminUserApi adminUserApi;
    @Resource
    private DeptApi deptApi;
    @Resource
    private PermissionApi permissionApi;
    @Resource
    private RoleApi roleApi;
    @Autowired(required = false)
    private BpmQueryMapper bpmQueryMapper;

    public AdminUserRespDTO getUser(String userId) {
        Long id = parseLong(userId);
        return id == null ? null : adminUserApi.getUser(id);
    }

    public List<AdminUserRespDTO> getUserList(Collection<String> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptyList();
        }
        List<Long> ids = userIds.stream().map(this::parseLong).filter(Objects::nonNull).collect(Collectors.toList());
        return ids.isEmpty() ? Collections.emptyList() : adminUserApi.getUserList(ids);
    }

    public Map<String, AdminUserRespDTO> getUserMap(Collection<String> userIds) {
        List<AdminUserRespDTO> list = getUserList(userIds);
        Map<String, AdminUserRespDTO> map = new HashMap<>(list.size());
        for (AdminUserRespDTO u : list) {
            map.put(String.valueOf(u.getId()), u);
        }
        return map;
    }

    public List<String> getUserIdsByRoleIds(Collection<String> roleIds) {
        if (CollUtil.isEmpty(roleIds)) {
            return Collections.emptyList();
        }
        List<Long> ids = roleIds.stream().map(this::parseLong).filter(Objects::nonNull).collect(Collectors.toList());
        if (ids.isEmpty()) {
            return Collections.emptyList();
        }
        Set<Long> userIds = permissionApi.getUserRoleIdListByRoleIds(ids);
        return userIds == null ? Collections.emptyList() : userIds.stream().map(String::valueOf).collect(Collectors.toList());
    }

    public DeptRespDTO getDept(Long deptId) {
        return deptId == null ? null : deptApi.getDept(deptId);
    }

    public AdminUserRespDTO getDeptLeader(Long deptId) {
        DeptRespDTO dept = getDept(deptId);
        if (dept == null || dept.getLeaderUserId() == null) {
            return null;
        }
        return adminUserApi.getUser(dept.getLeaderUserId());
    }

    /**
     * 获取连续多级部门主管（从当前部门向上追溯，level <= 0 表示追溯到顶）
     */
    public List<AdminUserRespDTO> getAncestorDeptLeaders(Long startDeptId, int maxLevel) {
        List<AdminUserRespDTO> leaders = new ArrayList<>();
        Set<Long> visited = new HashSet<>();
        Long currentDeptId = startDeptId;
        int depth = 0;
        while (currentDeptId != null && currentDeptId > 0 && (maxLevel <= 0 || depth < maxLevel)) {
            if (!visited.add(currentDeptId)) {
                break;
            }
            DeptRespDTO dept = deptApi.getDept(currentDeptId);
            if (dept == null) {
                break;
            }
            if (dept.getLeaderUserId() != null) {
                AdminUserRespDTO leader = adminUserApi.getUser(dept.getLeaderUserId());
                if (leader != null) {
                    leaders.add(leader);
                }
            }
            currentDeptId = dept.getParentId();
            depth++;
        }
        return leaders;
    }

    public List<Long> getUserRoleIds(Long userId) {
        if (userId == null || bpmQueryMapper == null) {
            return Collections.emptyList();
        }
        List<Long> roleIds = bpmQueryMapper.selectRoleIdsByUserId(userId);
        return CollUtil.isEmpty(roleIds) ? Collections.emptyList() : roleIds;
    }

    public List<String> getUserRoleIdStrs(String userId) {
        Long uid = parseLong(userId);
        if (uid == null) {
            return Collections.emptyList();
        }
        return getUserRoleIds(uid).stream().map(String::valueOf).collect(Collectors.toList());
    }

    public String getUserDeptIdStr(String userId) {
        AdminUserRespDTO user = getUser(userId);
        return (user != null && user.getDeptId() != null) ? String.valueOf(user.getDeptId()) : null;
    }

    public List<String> getUserActorIds(String userId) {
        Set<String> actorIds = new LinkedHashSet<>();
        if (StrUtil.isBlank(userId)) {
            return Collections.emptyList();
        }
        actorIds.add(userId);
        AdminUserRespDTO user = getUser(userId);
        if (user != null && user.getDeptId() != null) {
            actorIds.add(String.valueOf(user.getDeptId()));
        }
        Long uid = parseLong(userId);
        if (uid != null) {
            for (Long roleId : getUserRoleIds(uid)) {
                if (roleId != null) {
                    actorIds.add(String.valueOf(roleId));
                }
            }
        }
        return new ArrayList<>(actorIds);
    }

    /**
     * 将任务参与者（用户/角色/部门）展开为实际成员用户ID集合（去重）
     */
    public Set<Long> resolveTaskActorUserIds(Collection<BpmTaskActor> actors) {
        Set<Long> userIds = new LinkedHashSet<>();
        if (CollUtil.isEmpty(actors)) {
            return userIds;
        }
        List<String> roleIds = new ArrayList<>();
        List<Long> deptIds = new ArrayList<>();
        for (BpmTaskActor actor : actors) {
            if (actor == null || StrUtil.isBlank(actor.getActorId())) {
                continue;
            }
            if (ActorType.role.eq(actor.getActorType())) {
                roleIds.add(actor.getActorId());
            } else if (ActorType.department.eq(actor.getActorType())) {
                Long deptId = parseLong(actor.getActorId());
                if (deptId != null) {
                    deptIds.add(deptId);
                }
            } else {
                Long uid = parseLong(actor.getActorId());
                if (uid != null) {
                    userIds.add(uid);
                }
            }
        }
        if (CollUtil.isNotEmpty(roleIds)) {
            for (String uidStr : getUserIdsByRoleIds(roleIds)) {
                Long uid = parseLong(uidStr);
                if (uid != null) {
                    userIds.add(uid);
                }
            }
        }
        if (CollUtil.isNotEmpty(deptIds) && adminUserApi != null) {
            List<AdminUserRespDTO> deptUsers = adminUserApi.getUserListByDeptIds(deptIds);
            if (CollUtil.isNotEmpty(deptUsers)) {
                for (AdminUserRespDTO u : deptUsers) {
                    if (u != null && u.getId() != null) {
                        userIds.add(u.getId());
                    }
                }
            }
        }
        return userIds;
    }

    public Long parseLong(String val) {
        if (StrUtil.isBlank(val)) {
            return null;
        }
        try {
            return Long.valueOf(val.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
