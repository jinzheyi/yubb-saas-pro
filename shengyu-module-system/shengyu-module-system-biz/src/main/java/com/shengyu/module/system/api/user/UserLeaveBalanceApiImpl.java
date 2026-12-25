package com.shengyu.module.system.api.user;

import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import com.shengyu.module.system.service.user.UserLeaveBalanceService;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.util.List;

@Service
public class UserLeaveBalanceApiImpl implements UserLeaveBalanceApi {

    @Resource
    private UserLeaveBalanceService userLeaveBalanceService;

    @Override
    public UserLeaveBalanceRespDTO getBalance(Long userId, Integer year, String leaveType) {
        return userLeaveBalanceService.getBalance(userId, year, leaveType);
    }

    @Override
    public List<UserLeaveBalanceRespDTO> listUserBalances(Long userId, Integer year) {
        return userLeaveBalanceService.listUserBalances(userId, year);
    }

    @Override
    public void freezeDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        userLeaveBalanceService.freezeDays(userId, year, leaveType, days);
    }

    @Override
    public void deductDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        userLeaveBalanceService.deductDays(userId, year, leaveType, days);
    }

    @Override
    public void unfreezeDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        userLeaveBalanceService.unfreezeDays(userId, year, leaveType, days);
    }
}
