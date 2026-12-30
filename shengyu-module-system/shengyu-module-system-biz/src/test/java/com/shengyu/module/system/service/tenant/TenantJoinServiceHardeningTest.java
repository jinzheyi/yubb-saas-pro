package com.shengyu.module.system.service.tenant;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.platform.api.tenant.TenantApi;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.dal.dataobject.tenant.TenantInviteDO;
import com.shengyu.module.system.dal.dataobject.tenant.TenantJoinApplyDO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.mysql.tenant.TenantInviteMapper;
import com.shengyu.module.system.dal.mysql.tenant.TenantJoinApplyMapper;
import com.shengyu.module.system.dal.mysql.user.AdminUserMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static com.shengyu.module.system.enums.ErrorCodeConstants.USER_COUNT_MAX;
import static com.shengyu.module.system.enums.ErrorCodeConstants.USER_TENANT_INVITE_INVALID;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TenantJoinServiceHardeningTest {

    @Mock
    private TenantInviteMapper inviteMapper;
    @Mock
    private TenantJoinApplyMapper applyMapper;
    @Mock
    private AdminUserMapper userMapper;
    @Mock
    private TenantApi tenantApi;

    @InjectMocks
    private TenantJoinService tenantJoinService;

    @BeforeEach
    void setUp() {
        TenantContextHolder.setTenantId(200L);
    }

    @AfterEach
    void tearDown() {
        TenantContextHolder.clear();
    }

    @Test
    void joinByInviteCode_shouldFailWhenAtomicIncrementReturnsZero() {
        TenantInviteDO invite = new TenantInviteDO();
        invite.setId(11L);
        invite.setTenantId(200L);
        invite.setInviteCode("ABCD123456");
        invite.setStatus(CommonStatusEnum.ENABLE.getStatus());
        invite.setMaxUseCount(5);
        invite.setUsedCount(4);
        invite.setAutoApprove(false);

        when(inviteMapper.selectByCode("ABCD123456")).thenReturn(invite);
        when(userMapper.selectByTenantIdAndSaasUserId(200L, 900L)).thenReturn(null);
        when(applyMapper.selectByTenantAndSaasUser(200L, 900L)).thenReturn(null);
        when(inviteMapper.incrementUsedCountIfAvailable(11L)).thenReturn(0);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> tenantJoinService.joinByInviteCode("abcd123456", 900L, "张三"));
        assertEquals(USER_TENANT_INVITE_INVALID.getCode(), ex.getCode());
        verify(applyMapper, never()).insert(any(TenantJoinApplyDO.class));
    }

    @Test
    void joinByInviteCode_shouldIncrementUsedCountOnRejectedReapply() {
        TenantInviteDO invite = new TenantInviteDO();
        invite.setId(12L);
        invite.setTenantId(200L);
        invite.setInviteCode("REAPPLY001");
        invite.setStatus(CommonStatusEnum.ENABLE.getStatus());
        invite.setMaxUseCount(10);
        invite.setUsedCount(1);
        invite.setAutoApprove(false);

        TenantJoinApplyDO rejected = new TenantJoinApplyDO();
        rejected.setId(301L);
        rejected.setTenantId(200L);
        rejected.setSaasUserId(901L);
        rejected.setStatus(2);

        when(inviteMapper.selectByCode("REAPPLY001")).thenReturn(invite);
        when(userMapper.selectByTenantIdAndSaasUserId(200L, 901L)).thenReturn(null);
        when(applyMapper.selectByTenantAndSaasUser(200L, 901L)).thenReturn(rejected);
        when(inviteMapper.incrementUsedCountIfAvailable(12L)).thenReturn(1);

        TenantJoinApplyDO res = tenantJoinService.joinByInviteCode("REAPPLY001", 901L, "李四");
        assertEquals(0, res.getStatus());
        verify(inviteMapper).incrementUsedCountIfAvailable(12L);
        verify(applyMapper).updateById(rejected);
    }

    @Test
    void approve_shouldNotMarkApprovedWhenTenantQuotaExceeded() {
        TenantJoinApplyDO apply = new TenantJoinApplyDO();
        apply.setId(401L);
        apply.setTenantId(200L);
        apply.setSaasUserId(902L);
        apply.setStatus(0);
        apply.setRemark("王五");

        TenantRespDTO tenant = new TenantRespDTO();
        tenant.setId(200L);
        tenant.setAccountCount(5);

        when(applyMapper.selectById(401L)).thenReturn(apply);
        when(tenantApi.getTenant(200L)).thenReturn(tenant);
        when(userMapper.selectByTenantIdAndSaasUserId(200L, 902L)).thenReturn(null);
        when(userMapper.selectCount()).thenReturn(5L);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> tenantJoinService.approve(401L, true));
        assertEquals(USER_COUNT_MAX.getCode(), ex.getCode());
        verify(userMapper, never()).insert(any(AdminUserDO.class));
        verify(applyMapper, never()).updateById(any(TenantJoinApplyDO.class));
    }

    @Test
    void joinByInviteCode_shouldCompensateUsedCountWhenAutoApproveMemberCreateFails() {
        TenantInviteDO invite = new TenantInviteDO();
        invite.setId(13L);
        invite.setTenantId(200L);
        invite.setInviteCode("AUTOFAIL01");
        invite.setStatus(CommonStatusEnum.ENABLE.getStatus());
        invite.setMaxUseCount(5);
        invite.setUsedCount(0);
        invite.setAutoApprove(true);

        TenantRespDTO tenant = new TenantRespDTO();
        tenant.setId(200L);
        tenant.setAccountCount(2);

        when(inviteMapper.selectByCode("AUTOFAIL01")).thenReturn(invite);
        when(userMapper.selectByTenantIdAndSaasUserId(200L, 903L)).thenReturn(null);
        when(applyMapper.selectByTenantAndSaasUser(200L, 903L)).thenReturn(null);
        when(inviteMapper.incrementUsedCountIfAvailable(13L)).thenReturn(1);
        when(tenantApi.getTenant(200L)).thenReturn(tenant);
        when(userMapper.selectCount()).thenReturn(2L);

        ServiceException ex = assertThrows(ServiceException.class,
                () -> tenantJoinService.joinByInviteCode("AUTOFAIL01", 903L, "赵六"));
        assertEquals(USER_COUNT_MAX.getCode(), ex.getCode());
        verify(inviteMapper).decrementUsedCountIfPositive(13L);
        verify(applyMapper, never()).insert(any(TenantJoinApplyDO.class));
    }
}
