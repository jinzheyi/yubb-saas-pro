package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.module.system.api.dept.DeptApi;
import com.shengyu.module.system.api.dept.dto.DeptRespDTO;
import com.shengyu.module.system.api.permission.PermissionApi;
import com.shengyu.module.system.api.permission.RoleApi;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.springframework.stereotype.Component;

import javax.annotation.Resource;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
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
        Long currentDeptId = startDeptId;
        int depth = 0;
        while (currentDeptId != null && currentDeptId > 0 && (maxLevel <= 0 || depth < maxLevel)) {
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

    public List<String> getUserActorIds(String userId) {
        List<String> actorIds = new ArrayList<>();
        if (StrUtil.isBlank(userId)) {
            return actorIds;
        }
        actorIds.add(userId);
        AdminUserRespDTO user = getUser(userId);
        if (user != null && user.getDeptId() != null) {
            actorIds.add(String.valueOf(user.getDeptId()));
        }
        return actorIds;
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
