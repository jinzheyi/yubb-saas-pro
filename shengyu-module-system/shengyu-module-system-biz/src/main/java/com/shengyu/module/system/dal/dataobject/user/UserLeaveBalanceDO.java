package com.shengyu.module.system.dal.dataobject.user;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

@TableName("system_user_leave_balance")
@KeySequence("system_user_leave_balance_seq")
@Data
@EqualsAndHashCode(callSuper = true)
public class UserLeaveBalanceDO extends TenantBaseDO {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long userId;

    private Integer leaveYear;

    private String leaveType;

    private BigDecimal totalDays;

    private BigDecimal usedDays;

    private BigDecimal frozenDays;
}
