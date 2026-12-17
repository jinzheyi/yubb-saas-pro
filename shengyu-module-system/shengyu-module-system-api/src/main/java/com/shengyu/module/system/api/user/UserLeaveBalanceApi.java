package com.shengyu.module.system.api.user;

import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;

import java.math.BigDecimal;
import java.util.List;

/**
 * 用户假期余额 API（供 BPM 请假流程校验、冻结、扣减、退还调用）
 */
public interface UserLeaveBalanceApi {

    UserLeaveBalanceRespDTO getBalance(Long userId, Integer year, String leaveType);

    List<UserLeaveBalanceRespDTO> listUserBalances(Long userId, Integer year);

    /**
     * 冻结假期额度（发起申请后）
     */
    void freezeDays(Long userId, Integer year, String leaveType, BigDecimal days);

    /**
     * 正式扣减额度（审批通过后：年假/调休从冻结转已用；事假直接累计已用）
     */
    void deductDays(Long userId, Integer year, String leaveType, BigDecimal days);

    /**
     * 退还/解冻额度（驳回/撤销/终止后）
     */
    void unfreezeDays(Long userId, Integer year, String leaveType, BigDecimal days);
}
