package com.shengyu.module.system.service.user;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.platform.api.mail.MailSendApi;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.controller.admin.user.UserController;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserSaveReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserUpdateStatusReqVO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.shengyu.module.system.dal.mysql.dept.UserDeptMapper;
import com.shengyu.module.system.dal.mysql.dept.UserPostMapper;
import com.shengyu.module.system.dal.mysql.user.AdminUserMapper;
import com.shengyu.module.system.dal.mysql.user.SaasUserMapper;
import com.shengyu.module.system.service.dept.DeptService;
import com.shengyu.module.system.service.dept.PostService;
import com.shengyu.module.system.service.im.ImCacheService;
import com.shengyu.module.system.service.notify.NotifySendService;
import com.shengyu.module.system.service.permission.PermissionService;
import com.shengyu.module.system.service.tenant.TenantService;
import com.shengyu.module.system.service.tenant.handler.TenantInfoHandler;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Collections;
import java.util.Set;
import java.util.function.Consumer;

import static com.shengyu.module.system.enums.ErrorCodeConstants.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminUserInviteHardeningTest {

    @Mock
    private AdminUserMapper userMapper;
    @Mock
    private SaasUserMapper saasUserMapper;
    @Mock
    private DeptService deptService;
    @Mock
    private PostService postService;
    @Mock
    private PermissionService permissionService;
    @Mock
    private PasswordEncoder passwordEncoder;
    @Mock
    private TenantService tenantService;
    @Mock
    private UserPostMapper userPostMapper;
    @Mock
    private UserDeptMapper userDeptMapper;
    @Mock
    private MailSendApi mailSendApi;
    @Mock
    private NotifySendService notifySendService;
    @Mock
    private ImCacheService imCacheService;

    @InjectMocks
    private AdminUserServiceImpl userService;

    @BeforeEach
    void setUp() {
        TenantContextHolder.setTenantId(100L);
    }

    @AfterEach
    void tearDown() {
        TenantContextHolder.clear();
    }

    @Test
    void validateUsernameExists_shouldRejectEmailAndMobileBoundToDifferentSaasUsers() {
        SaasUserDO emailOwner = new SaasUserDO();
        emailOwner.setId(1L);
        emailOwner.setUsername("alice@example.com");

        SaasUserDO mobileOwner = new SaasUserDO();
        mobileOwner.setId(2L);
        mobileOwner.setMobile("13800138000");

        when(saasUserMapper.selectByUsername("alice@example.com")).thenReturn(emailOwner);
        when(saasUserMapper.selectByMobile("13800138000")).thenReturn(mobileOwner);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> userService.validateUsernameExists("alice@example.com", "13800138000"));
        assertEquals(USER_EMAIL_MOBILE_MISMATCH.getCode(), ex.getCode());
    }

    @Test
    void createUser_shouldNormalizeSetDeptIdIgnoreMailFailureAndSendToExistingUser() {
        doAnswer(invocation -> {
            TenantInfoHandler handler = invocation.getArgument(0);
            TenantRespDTO tenant = new TenantRespDTO();
            tenant.setId(100L);
            tenant.setAccountCount(50);
            handler.handle(tenant);
            return null;
        }).when(tenantService).handleTenantInfo(any());
        when(userMapper.selectCount()).thenReturn(1L);

        SaasUserDO existing = new SaasUserDO();
        existing.setId(88L);
        existing.setUsername("bob@example.com");
        when(saasUserMapper.selectByUsername("bob@example.com")).thenReturn(existing);
        when(userMapper.selectByTenantIdAndSaasUserId(100L, 88L)).thenReturn(null);

        doAnswer(invocation -> {
            AdminUserDO u = invocation.getArgument(0);
            u.setId(500L);
            u.setTenantId(100L);
            return 1;
        }).when(userMapper).insert(any(AdminUserDO.class));
        when(userDeptMapper.selectListByUserId(500L)).thenReturn(Collections.emptyList());

        TenantRespDTO tenantResp = new TenantRespDTO();
        tenantResp.setId(100L);
        tenantResp.setName("演示企业");
        when(tenantService.getTenantById(100L)).thenReturn(tenantResp);
        // 模拟邮件通道异常：不应阻断或回滚建人主流程
        when(mailSendApi.sendSingleMail(anyString(), any(), any(), anyString(), anyMap()))
                .thenThrow(new RuntimeException("SMTP timeout"));

        UserSaveReqVO reqVO = new UserSaveReqVO();
        reqVO.setUsername("  Bob@Example.COM ");
        reqVO.setNickname("  鲍勃  ");
        reqVO.setDeptIdList(Set.of(10L));

        Long createdId = userService.createUser(reqVO);
        assertEquals(500L, createdId);
        assertEquals("bob@example.com", reqVO.getUsername());
        assertEquals("鲍勃", reqVO.getNickname());

        ArgumentCaptor<AdminUserDO> userCaptor = ArgumentCaptor.forClass(AdminUserDO.class);
        verify(userMapper).insert(userCaptor.capture());
        assertEquals(10L, userCaptor.getValue().getDeptId());
        assertEquals(CommonStatusEnum.AWAIT.getStatus(), userCaptor.getValue().getStatus());
        // 已有平台账号也应触发邮件通知
        verify(mailSendApi).sendSingleMail(eq("bob@example.com"), isNull(), any(), eq("tenant-add-user"), anyMap());
    }

    @Test
    void createUser_shouldCompensateSaasUserWhenTenantInsertFails() {
        doAnswer(invocation -> {
            TenantInfoHandler handler = invocation.getArgument(0);
            TenantRespDTO tenant = new TenantRespDTO();
            tenant.setId(100L);
            tenant.setAccountCount(50);
            handler.handle(tenant);
            return null;
        }).when(tenantService).handleTenantInfo(any());
        when(userMapper.selectCount()).thenReturn(0L);
        when(saasUserMapper.selectByUsername("new@example.com")).thenReturn(null);
        when(passwordEncoder.encode(anyString())).thenAnswer(inv -> {
            String raw = inv.getArgument(0);
            // 校验强随机密码长度 >= 12，且不再使用固定前缀
            assertTrue(raw.length() >= 12);
            assertFalse(raw.startsWith("shengyukj"));
            return "ENC:" + raw;
        });
        doAnswer(invocation -> {
            SaasUserDO su = invocation.getArgument(0);
            su.setId(999L);
            return 1;
        }).when(saasUserMapper).insert(any(SaasUserDO.class));
        when(userMapper.insert(any(AdminUserDO.class))).thenThrow(new RuntimeException("DB write error"));

        UserSaveReqVO reqVO = new UserSaveReqVO();
        reqVO.setUsername("new@example.com");
        reqVO.setNickname("新成员");

        assertThrows(RuntimeException.class, () -> userService.createUser(reqVO));
        verify(saasUserMapper).deleteById(999L);
    }

    @Test
    void deleteUser_shouldAlsoCleanupUserDeptRelations() {
        AdminUserDO user = new AdminUserDO();
        user.setId(77L);
        when(userMapper.selectById(77L)).thenReturn(user);

        userService.deleteUser(77L);

        verify(userPostMapper).deleteByUserId(77L);
        verify(userDeptMapper).deleteListByUserId(77L);
        verify(permissionService).processUserDeleted(77L);
        verify(imCacheService).evictUserCache(77L);
    }

    @Test
    void resendInvite_shouldRejectNonAwaitUser() {
        AdminUserDO active = new AdminUserDO();
        active.setId(66L);
        active.setStatus(CommonStatusEnum.ENABLE.getStatus());
        when(userMapper.selectById(66L)).thenReturn(active);

        ServiceException ex = assertThrows(ServiceException.class, () -> userService.resendInvite(66L));
        assertEquals(USER_RESEND_INVITE_ONLY_AWAIT.getCode(), ex.getCode());
    }

    @Test
    void controllerUpdateUserStatus_shouldRejectForcingAwaitToEnable() {
        UserController controller = new UserController();
        AdminUserService mockService = mock(AdminUserService.class);
        ReflectionTestUtils.setField(controller, "userService", mockService);

        UserRespVO awaitUser = new UserRespVO();
        awaitUser.setId(55L);
        awaitUser.setStatus(CommonStatusEnum.AWAIT.getStatus());
        when(mockService.getUser(55L)).thenReturn(awaitUser);

        UserUpdateStatusReqVO reqVO = new UserUpdateStatusReqVO();
        reqVO.setId(55L);
        reqVO.setStatus(CommonStatusEnum.ENABLE.getStatus());

        ServiceException ex = assertThrows(ServiceException.class, () -> controller.updateUserStatus(reqVO));
        assertEquals(USER_AWAIT_CANNOT_FORCE_ENABLE.getCode(), ex.getCode());
        verify(mockService, never()).updateUserStatus(anyLong(), anyInt());
    }
}
