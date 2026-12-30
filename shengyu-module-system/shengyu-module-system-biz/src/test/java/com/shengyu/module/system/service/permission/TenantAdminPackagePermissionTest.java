package com.shengyu.module.system.service.permission;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.platform.api.tenant.TenantApi;
import com.shengyu.module.platform.api.tenant.TenantMenuApi;
import com.shengyu.module.platform.api.tenant.TenantPackageApi;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuListReqDTO;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuRespDTO;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.dal.mysql.plug.PlugTenantMapper;
import com.shengyu.module.system.service.tenant.TenantService;
import com.shengyu.module.system.service.tenant.TenantServiceImpl;
import com.shengyu.module.system.service.user.AdminUserService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TenantAdminPackagePermissionTest {

    @Mock
    private AdminUserService adminUserService;
    @Mock
    private TenantMenuApi tenantMenuApi;
    @Mock
    private TenantService tenantService;
    @InjectMocks
    private PermissionServiceImpl permissionService;

    @Mock
    private TenantApi tenantApi;
    @Mock
    private TenantPackageApi tenantPackageApi;
    @Mock
    private PlugTenantMapper plugTenantMapper;
    @InjectMocks
    private TenantServiceImpl tenantServiceImpl;

    @BeforeEach
    void setUp() {
        TenantContextHolder.setTenantId(100L);
    }

    @AfterEach
    void tearDown() {
        TenantContextHolder.clear();
    }

    @Test
    void hasAnyPermissions_shouldDenyTenantAdminWhenPermissionOutsidePackage() {
        when(adminUserService.hasTenantAdmin(10L)).thenReturn(true);
        // 该权限对应的菜单编号为 200（高级套餐功能）
        when(tenantMenuApi.getMenuIdListByPermissionFromCache("enterprise:report:export"))
                .thenReturn(List.of(200L));
        // 当前租户套餐 + 插件仅授权菜单 100
        when(tenantService.getMentIdList()).thenReturn(Set.of(100L));
        TenantMenuRespDTO allowedMenu = new TenantMenuRespDTO();
        allowedMenu.setId(100L);
        when(tenantMenuApi.getTenantMenuList(any(TenantMenuListReqDTO.class)))
                .thenReturn(List.of(allowedMenu));

        assertFalse(permissionService.hasAnyPermissions(10L, "enterprise:report:export"));
    }

    @Test
    void hasAnyPermissions_shouldAllowTenantAdminWhenPermissionInsidePackage() {
        when(adminUserService.hasTenantAdmin(10L)).thenReturn(true);
        when(tenantMenuApi.getMenuIdListByPermissionFromCache("system:user:list"))
                .thenReturn(List.of(100L, 101L));
        when(tenantService.getMentIdList()).thenReturn(Set.of(100L));
        TenantMenuRespDTO allowedMenu = new TenantMenuRespDTO();
        allowedMenu.setId(100L);
        when(tenantMenuApi.getTenantMenuList(any(TenantMenuListReqDTO.class)))
                .thenReturn(List.of(allowedMenu));

        assertTrue(permissionService.hasAnyPermissions(10L, "system:user:list"));
    }

    @Test
    void getAdminTenantPackageAndPlugMenu_shouldReturnEmptyWhenPackageHasNoMenus() {
        when(tenantService.getMentIdList()).thenReturn(Collections.emptySet());

        List<TenantMenuRespDTO> result = permissionService.getAdminTenantPackageAndPlugMenu();
        assertTrue(result.isEmpty());
        verify(tenantMenuApi, never()).getTenantMenuList(any());
    }

    @Test
    void getMentIdList_shouldReturnMutableEmptySetWhenPackageIsNull() {
        TenantRespDTO tenant = new TenantRespDTO();
        tenant.setId(100L);
        tenant.setPackageId(999L);
        tenant.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(tenantApi.getTenant(100L)).thenReturn(tenant);
        when(tenantPackageApi.getTenantPackage(999L)).thenReturn(null);
        when(plugTenantMapper.selectListStatusAndEnable()).thenReturn(Collections.emptyList());

        Set<Long> menuIds = tenantServiceImpl.getMentIdList();
        assertNotNull(menuIds);
        assertTrue(menuIds.isEmpty());
        assertDoesNotThrow(() -> menuIds.add(1L));
    }

    @Test
    void getMentIdList_shouldGrantAllEnabledNormalMenusForSystemTenant() {
        TenantRespDTO systemTenant = new TenantRespDTO();
        systemTenant.setId(100L);
        systemTenant.setPackageId(0L);
        systemTenant.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(tenantApi.getTenant(100L)).thenReturn(systemTenant);
        TenantMenuRespDTO m1 = new TenantMenuRespDTO();
        m1.setId(1L);
        TenantMenuRespDTO m2 = new TenantMenuRespDTO();
        m2.setId(2L);
        when(tenantMenuApi.getTenantMenuList(any(TenantMenuListReqDTO.class))).thenReturn(List.of(m1, m2));
        when(plugTenantMapper.selectListStatusAndEnable()).thenReturn(Collections.emptyList());

        Set<Long> menuIds = tenantServiceImpl.getMentIdList();
        assertEquals(Set.of(1L, 2L), menuIds);
        verify(tenantPackageApi, never()).getTenantPackage(anyLong());
    }
}
