package com.shengyu.module.platform.service.tenant;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.platform.api.mail.MailSendApi;
import com.shengyu.module.platform.controller.platform.tenant.PlatformTenantController;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantCreateReqVO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantDO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantPackageDO;
import com.shengyu.module.platform.dal.mysql.tenant.TenantMapper;
import com.shengyu.module.system.api.notify.NotifyTemplateApi;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;

import static com.shengyu.module.system.enums.ErrorCodeConstants.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PlatformTenantCreateHardeningTest {

    @Mock
    private TenantMapper tenantMapper;
    @Mock
    private TenantPackageService tenantPackageService;
    @Mock
    private AdminUserApi adminUserApi;
    @Mock
    private MailSendApi mailSendApi;
    @Mock
    private NotifyTemplateApi notifyTemplateApi;

    @InjectMocks
    private PlatformTenantServiceImpl platformTenantService;

    private TenantCreateReqVO baseReq() {
        TenantCreateReqVO req = new TenantCreateReqVO();
        req.setName("  星辰示范企业  ");
        req.setContactName("  张三  ");
        req.setContactMobile(" 13800138000 ");
        req.setUsername("  Admin@Demo.COM ");
        req.setPackageId(1L);
        req.setAccountCount(20);
        req.setStatus(CommonStatusEnum.ENABLE.getStatus());
        req.setExpireTime(LocalDateTime.now().plusDays(30));
        req.setWebsite("HTTPS://Demo.Example.COM/login");
        return req;
    }

    @Test
    void controllerCreateTenant_shouldStripExternalOwnerSaasUserId() {
        PlatformTenantController controller = new PlatformTenantController();
        PlatformTenantService mockService = mock(PlatformTenantService.class);
        ReflectionTestUtils.setField(controller, "platformTenantService", mockService);

        TenantCreateReqVO req = baseReq();
        req.setOwnerSaasUserId(999L);
        when(mockService.createTenant(req)).thenReturn(10L);

        controller.createTenant(req);

        assertNull(req.getOwnerSaasUserId());
        verify(mockService).createTenant(req);
    }

    @Test
    void createTenant_shouldRejectBlankUsernameWithoutOwnerSaasUserId() {
        TenantCreateReqVO req = baseReq();
        req.setUsername("   ");
        req.setOwnerSaasUserId(null);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> platformTenantService.createTenant(req));
        assertEquals(TENANT_CREATE_USERNAME_REQUIRED.getCode(), ex.getCode());
    }

    @Test
    void createTenant_shouldRejectPastExpireTime() {
        TenantCreateReqVO req = baseReq();
        req.setExpireTime(LocalDateTime.now().minusMinutes(5));

        ServiceException ex = assertThrows(ServiceException.class,
                () -> platformTenantService.createTenant(req));
        assertEquals(TENANT_EXPIRE_TIME_INVALID.getCode(), ex.getCode());
    }

    @Test
    void createTenant_shouldRejectWebsiteDuplicateWithLegacyProtocolPrefix() {
        TenantCreateReqVO req = baseReq();
        when(tenantMapper.selectByName("星辰示范企业")).thenReturn(null);
        when(tenantMapper.selectByWebsite("demo.example.com")).thenReturn(null);

        TenantDO legacy = new TenantDO();
        legacy.setId(88L);
        legacy.setWebsite("https://demo.example.com");
        when(tenantMapper.selectByWebsite("https://demo.example.com")).thenReturn(legacy);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> platformTenantService.createTenant(req));
        assertEquals(TENANT_WEBSITE_DUPLICATE.getCode(), ex.getCode());
    }

    @Test
    void createTenant_shouldNormalizeFieldsAndUpdateContactUserId() {
        TenantCreateReqVO req = baseReq();
        when(tenantMapper.selectByName("星辰示范企业")).thenReturn(null);
        when(tenantMapper.selectByWebsite(anyString())).thenReturn(null);
        TenantPackageDO pkg = new TenantPackageDO();
        pkg.setId(1L);
        pkg.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(tenantPackageService.validTenantPackage(1L)).thenReturn(pkg);

        doAnswer(inv -> {
            TenantDO t = inv.getArgument(0);
            t.setId(500L);
            return 1;
        }).when(tenantMapper).insert(any(TenantDO.class));
        when(adminUserApi.createUser(any(), anyString())).thenReturn(700L);

        Long id = platformTenantService.createTenant(req);
        assertEquals(500L, id);

        ArgumentCaptor<TenantDO> insertCaptor = ArgumentCaptor.forClass(TenantDO.class);
        verify(tenantMapper).insert(insertCaptor.capture());
        assertEquals("星辰示范企业", insertCaptor.getValue().getName());
        assertEquals("张三", insertCaptor.getValue().getContactName());
        assertEquals("13800138000", insertCaptor.getValue().getContactMobile());
        assertEquals("admin@demo.com", insertCaptor.getValue().getContactUserName());
        assertEquals("demo.example.com", insertCaptor.getValue().getWebsite());

        ArgumentCaptor<TenantDO> updateCaptor = ArgumentCaptor.forClass(TenantDO.class);
        verify(tenantMapper).updateById(updateCaptor.capture());
        assertEquals(500L, updateCaptor.getValue().getId());
        assertEquals(700L, updateCaptor.getValue().getContactUserId());
    }

    @Test
    void resetTenantAdminPassword_shouldNotFailWhenMailSendingThrows() {
        TenantDO tenant = new TenantDO();
        tenant.setId(500L);
        tenant.setName("星辰示范企业");
        tenant.setContactUserId(700L);
        when(tenantMapper.selectById(500L)).thenReturn(tenant);

        AdminUserRespDTO admin = new AdminUserRespDTO();
        admin.setId(700L);
        admin.setUsername("admin@demo.com");
        admin.setEmail("admin@demo.com");
        when(adminUserApi.getUser(700L)).thenReturn(admin);
        when(mailSendApi.sendSingleMail(anyString(), anyLong(), anyInt(), anyString(), anyMap()))
                .thenThrow(new RuntimeException("SMTP unavailable"));

        assertDoesNotThrow(() -> platformTenantService.resetTenantAdminPassword(500L, "NewPass123!"));
        verify(adminUserApi).resetUserPassword(700L, "NewPass123!");
    }
}
