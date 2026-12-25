package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.bpm.core.spi.BpmMatrixLookupSpi;
import com.shengyu.module.system.api.dept.dto.DeptRespDTO;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.*;

/**
 * 审批矩阵组织与人员解析 SPI 实现（对接 yubb-saas-pro system 模块）
 */
@Component
public class BpmMatrixLookupSpiImpl implements BpmMatrixLookupSpi {

    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Override
    public Map<String, String> getUserNames(Collection<String> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptyMap();
        }
        Map<String, AdminUserRespDTO> userMap = bpmSystemUserHelper.getUserMap(userIds);
        Map<String, String> names = new HashMap<>(userMap.size());
        userMap.forEach((id, u) -> {
            if (u != null && u.getNickname() != null) {
                names.put(id, u.getNickname());
            }
        });
        return names;
    }

    @Override
    public List<String> getDeptAncestorIds(String deptId) {
        Long id = bpmSystemUserHelper.parseLong(deptId);
        if (id == null) {
            return Collections.emptyList();
        }
        List<String> ancestors = new ArrayList<>();
        Set<Long> visited = new HashSet<>();
        Long cur = id;
        while (cur != null && cur > 0 && visited.add(cur)) {
            ancestors.add(String.valueOf(cur));
            DeptRespDTO dept = bpmSystemUserHelper.getDept(cur);
            if (dept == null) {
                break;
            }
            cur = dept.getParentId();
        }
        return ancestors;
    }

    @Override
    public List<String> getUserIdsByRoles(Collection<String> roleIds) {
        return bpmSystemUserHelper.getUserIdsByRoleIds(roleIds);
    }

    @Override
    public List<String> getDeptLeaderIds(Collection<String> deptIds) {
        if (CollUtil.isEmpty(deptIds)) {
            return Collections.emptyList();
        }
        List<String> leaders = new ArrayList<>();
        for (String deptIdStr : deptIds) {
            Long deptId = bpmSystemUserHelper.parseLong(deptIdStr);
            if (deptId == null) {
                continue;
            }
            DeptRespDTO dept = bpmSystemUserHelper.getDept(deptId);
            if (dept != null && dept.getLeaderUserId() != null) {
                leaders.add(String.valueOf(dept.getLeaderUserId()));
            }
        }
        return leaders;
    }

    @Override
    public Set<String> filterActiveUserIds(Collection<String> userIds) {
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptySet();
        }
        Map<String, AdminUserRespDTO> userMap = bpmSystemUserHelper.getUserMap(userIds);
        Set<String> active = new LinkedHashSet<>();
        for (String uid : userIds) {
            AdminUserRespDTO user = userMap.get(uid);
            if (user != null && Objects.equals(user.getStatus(), 0)) {
                active.add(uid);
            }
        }
        return active;
    }
}
