package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.module.system.api.user.UserLeaveBalanceApi;
import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class LeaveBalanceBpmActionTest {

    @Test
    void testMixedLeaveTypesFreezeAndDeductOnlyQuotaTypes() {
        UserLeaveBalanceApi balanceApi = mock(UserLeaveBalanceApi.class);
        UserLeaveBalanceRespDTO annualDto = new UserLeaveBalanceRespDTO();
        annualDto.setTotalDays(new BigDecimal("10"));
        annualDto.setAvailableDays(new BigDecimal("8"));
        UserLeaveBalanceRespDTO familyDto = new UserLeaveBalanceRespDTO();
        familyDto.setTotalDays(BigDecimal.ZERO);
        familyDto.setAvailableDays(BigDecimal.ZERO);

        when(balanceApi.getBalance(eq(93000101L), anyInt(), eq("annual"))).thenReturn(annualDto);
        when(balanceApi.getBalance(eq(93000101L), anyInt(), eq("family"))).thenReturn(familyDto);

        LeaveBalanceBpmAction action = new LeaveBalanceBpmAction();
        ReflectionTestUtils.setField(action, "userLeaveBalanceApi", balanceApi);

        Map<String, Object> params = Map.of(
                "userId", "93000101",
                "leaveDetails", List.of(
                        Map.of("leaveType", "annual", "duration", 7.0),
                        Map.of("leaveType", "family", "duration", 1.0)
                )
        );

        Map<String, Object> checkRes = action.checkBeforeSubmit(params);
        assertEquals(true, checkRes.get("valid"));

        Map<String, Object> freezeRes = action.freezeOnStart(params);
        assertEquals(new BigDecimal("1.00"), freezeRes.get("days"));
        verify(balanceApi).freezeDays(eq(93000101L), anyInt(), eq("annual"), eq(new BigDecimal("1.00")));
        verify(balanceApi, never()).freezeDays(eq(93000101L), anyInt(), eq("family"), org.mockito.ArgumentMatchers.any());

        Map<String, Object> deductRes = action.deductOnApprove(params);
        assertEquals(new BigDecimal("1.00"), deductRes.get("days"));
        verify(balanceApi).deductDays(eq(93000101L), anyInt(), eq("annual"), eq(new BigDecimal("1.00")));
        verify(balanceApi, never()).deductDays(eq(93000101L), anyInt(), eq("family"), org.mockito.ArgumentMatchers.any());
    }
}
