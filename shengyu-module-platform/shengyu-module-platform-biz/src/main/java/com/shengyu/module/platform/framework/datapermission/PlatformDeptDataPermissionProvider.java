package com.shengyu.module.platform.framework.datapermission;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.datapermission.core.rule.dept.DeptDataPermissionProvider;
import com.shengyu.framework.datapermission.core.rule.dept.dto.DeptDataPermissionRespDTO;
import com.shengyu.module.platform.api.permission.PlatformPermissionApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * platform 侧部门数据权限提供者。
 */
@Component
@RequiredArgsConstructor
public class PlatformDeptDataPermissionProvider implements DeptDataPermissionProvider {

    private final PlatformPermissionApi permissionApi;

    @Override
    public DeptDataPermissionRespDTO getDeptDataPermission(Long userId) {
        com.shengyu.module.platform.api.permission.dto.DeptDataPermissionRespDTO source =
                permissionApi.getDeptDataPermission(userId);
        DeptDataPermissionRespDTO target = new DeptDataPermissionRespDTO();
        BeanUtil.copyProperties(source, target);
        return target;
    }

    @Override
    public boolean supports(Integer userType) {
        return UserTypeEnum.PLATFORM.getValue().equals(userType);
    }

}
