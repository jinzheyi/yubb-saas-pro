package com.shengyu.module.system.service.user;

import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;

import java.math.BigDecimal;
import java.util.List;

public interface UserLeaveBalanceService {

    UserLeaveBalanceRespDTO getBalance(Long userId, Integer year, String leaveType);

    List<UserLeaveBalanceRespDTO> listUserBalances(Long userId, Integer year);

    void freezeDays(Long userId, Integer year, String leaveType, BigDecimal days);

    void deductDays(Long userId, Integer year, String leaveType, BigDecimal days);

    void unfreezeDays(Long userId, Integer year, String leaveType, BigDecimal days);

    void saveBalance(Long userId, Integer year, String leaveType, BigDecimal totalDays);
}
