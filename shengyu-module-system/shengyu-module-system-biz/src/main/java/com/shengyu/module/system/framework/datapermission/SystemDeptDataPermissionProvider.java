package com.shengyu.module.system.framework.datapermission;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.datapermission.core.rule.dept.DeptDataPermissionProvider;
import com.shengyu.framework.datapermission.core.rule.dept.dto.DeptDataPermissionRespDTO;
import com.shengyu.module.system.api.permission.PermissionApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * system 侧部门数据权限提供者。
 */
@Component
@RequiredArgsConstructor
public class SystemDeptDataPermissionProvider implements DeptDataPermissionProvider {

    private final PermissionApi permissionApi;

    @Override
    public DeptDataPermissionRespDTO getDeptDataPermission(Long userId) {
        com.shengyu.module.system.api.permission.dto.DeptDataPermissionRespDTO source =
                permissionApi.getDeptDataPermission(userId);
        DeptDataPermissionRespDTO target = new DeptDataPermissionRespDTO();
        BeanUtil.copyProperties(source, target);
        return target;
    }

    @Override
    public boolean supports(Integer userType) {
        return UserTypeEnum.ADMIN.getValue().equals(userType);
    }

}
