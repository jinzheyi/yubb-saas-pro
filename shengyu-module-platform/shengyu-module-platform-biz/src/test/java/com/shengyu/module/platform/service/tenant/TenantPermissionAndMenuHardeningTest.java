package com.shengyu.module.platform.service.tenant;

import com.shengyu.framework.common.enums.CommonConstants;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.permission.MenuTypeEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.platform.controller.platform.tenant.vo.packages.TenantPackageUpdateReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantUpdateReqVO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantDO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantMenuDO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantPackageDO;
import com.shengyu.module.platform.dal.mysql.tenant.TenantMapper;
import com.shengyu.module.platform.dal.mysql.tenant.TenantMenuMapper;
import com.shengyu.module.platform.dal.mysql.tenant.TenantPackageMapper;
import com.shengyu.module.system.api.permission.PermissionApi;
import com.shengyu.module.system.api.permission.RoleApi;
import com.shengyu.module.system.api.permission.dto.RoleSimpleRespDTO;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

import static com.shengyu.module.system.enums.ErrorCodeConstants.MENU_PARENT_ERROR;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_CAN_NOT_UPDATE_SYSTEM;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TenantPermissionAndMenuHardeningTest {

    @Mock
    private TenantMenuMapper tenantMenuMapper;
    @InjectMocks
    private TenantMenuServiceImpl tenantMenuService;

    @Mock
    private TenantPackageMapper tenantPackageMapper;
    @Mock
    private PlatformTenantService platformTenantServiceMock;
    @InjectMocks
    private TenantPackageServiceImpl tenantPackageService;

    @Mock
    private TenantMapper tenantMapper;
    @Mock
    private RoleApi roleApi;
    @Mock
    private PermissionApi permissionApi;
    @Mock
    private TenantMenuService tenantMenuServiceMock;
    @InjectMocks
    private PlatformTenantServiceImpl platformTenantService;

    @Test
    void validateParentMenu_shouldRejectCircularAncestorChain() {
        // A(1) -> B(2)，尝试把 B(2) 设为 A(1) 的父菜单，形成环
        TenantMenuDO menuB = new TenantMenuDO();
        menuB.setId(2L);
        menuB.setParentId(1L);
        menuB.setType(MenuTypeEnum.DIR.getType());
        when(tenantMenuMapper.selectById(2L)).thenReturn(menuB);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> tenantMenuService.validateParentMenu(2L, 1L));
        assertEquals(MENU_PARENT_ERROR.getCode(), ex.getCode());
    }

    @Test
    void updateTenantPackage_shouldIgnoreSetIterationOrderDifference() {
        TenantPackageDO existing = new TenantPackageDO();
        existing.setId(10L);
        existing.setName("基础套餐");
        existing.setMenuIds(new LinkedHashSet<>(Arrays.asList(1L, 2L, 3L)));
        when(tenantPackageMapper.selectById(10L)).thenReturn(existing);

        TenantPackageUpdateReqVO req = new TenantPackageUpdateReqVO();
        req.setId(10L);
        req.setName("基础套餐");
        req.setStatus(CommonStatusEnum.ENABLE.getStatus());
        req.setMenuIds(new LinkedHashSet<>(Arrays.asList(3L, 1L, 2L)));

        tenantPackageService.updateTenantPackage(req);

        verify(platformTenantServiceMock, never()).getTenantListByPackageId(anyLong());
        verify(platformTenantServiceMock, never()).updateTenantRoleMenu(anyLong(), anySet());
    }

    @Test
    void updateTenantRoleMenu_shouldPreserveInstalledPluginMenus() {
        RoleSimpleRespDTO role = new RoleSimpleRespDTO();
        role.setId(50L);
        role.setTenantId(100L);
        when(roleApi.getRoleListByStatus(null)).thenReturn(List.of(role));
        // 角色当前拥有：普通菜单 1（保留）、普通菜单 2（被新套餐移除）、插件菜单 99（应保留！）
        when(permissionApi.getRoleMenuListByRoleId(50L)).thenReturn(Set.of(1L, 2L, 99L));

        TenantMenuDO normalMenu2 = new TenantMenuDO();
        normalMenu2.setId(2L);
        normalMenu2.setDimension(CommonConstants.MenuDimensionEnum.MENU.getCode());
        when(tenantMenuServiceMock.getMenu(2L)).thenReturn(normalMenu2);

        TenantMenuDO plugMenu99 = new TenantMenuDO();
        plugMenu99.setId(99L);
        plugMenu99.setDimension(CommonConstants.MenuDimensionEnum.PLUG.getCode());
        when(tenantMenuServiceMock.getMenu(99L)).thenReturn(plugMenu99);

        platformTenantService.updateTenantRoleMenu(100L, Set.of(1L, 3L));

        @SuppressWarnings("unchecked")
        ArgumentCaptor<Set<Long>> captor = ArgumentCaptor.forClass(Set.class);
        verify(permissionApi).assignRoleMenu(eq(50L), captor.capture());
        assertEquals(Set.of(1L, 99L), captor.getValue());
    }

    @Test
    void deleteTenant_shouldProtectSystemTenant() {
        TenantDO systemTenant = new TenantDO();
        systemTenant.setId(1L);
        systemTenant.setPackageId(0L);
        when(tenantMapper.selectById(1L)).thenReturn(systemTenant);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> platformTenantService.deleteTenant(1L));
        assertEquals(TENANT_CAN_NOT_UPDATE_SYSTEM.getCode(), ex.getCode());
        verify(tenantMapper, never()).deleteById(1L);
    }

    @Test
    void updateTenant_shouldRejectChangingSystemTenantPackage() {
        TenantDO systemTenant = new TenantDO();
        systemTenant.setId(1L);
        systemTenant.setPackageId(0L);
        when(tenantMapper.selectById(1L)).thenReturn(systemTenant);

        TenantUpdateReqVO req = new TenantUpdateReqVO();
        req.setId(1L);
        req.setName("系统租户");
        req.setContactName("超管");
        req.setPackageId(2L);
        req.setStatus(CommonStatusEnum.ENABLE.getStatus());
        req.setAccountCount(100);
        req.setExpireTime(LocalDateTime.now().plusYears(1));

        ServiceException ex = assertThrows(ServiceException.class,
                () -> platformTenantService.updateTenant(req));
        assertEquals(TENANT_CAN_NOT_UPDATE_SYSTEM.getCode(), ex.getCode());
    }
}
