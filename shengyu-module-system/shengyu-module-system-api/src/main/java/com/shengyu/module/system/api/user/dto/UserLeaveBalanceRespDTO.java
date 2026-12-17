package com.shengyu.module.system.api.user.dto;

import lombok.Data;

import java.math.BigDecimal;

@Data
public class UserLeaveBalanceRespDTO {

    private Long id;
    private Long userId;
    private Integer leaveYear;
    private String leaveType;
    private BigDecimal totalDays;
    private BigDecimal usedDays;
    private BigDecimal frozenDays;
    private BigDecimal availableDays;
}
