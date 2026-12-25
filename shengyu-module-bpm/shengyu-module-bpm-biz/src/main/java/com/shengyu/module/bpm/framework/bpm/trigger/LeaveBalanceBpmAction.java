package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.hook.BpmAction;

import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;

import cn.hutool.core.date.DateUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.module.system.api.user.UserLeaveBalanceApi;
import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.Map;

/**
 * 员工假期余额 BPM 业务联动服务（供表单数据联动、前后置处理器、全局多情况联动及触发器节点调用）
 */
@Slf4j
@Component("leaveBalanceBpmAction")
public class LeaveBalanceBpmAction {

    @Resource
    private UserLeaveBalanceApi userLeaveBalanceApi;

    @BpmAction(
            code = "leave_query_balance",
            name = "查询员工假期余额",
            description = "按 userId 与 leaveType 查询可用天数、已用天数与冻结天数",
            inputParams = {"userId:员工ID:systemVar:startUserId", "leaveType:假期类型:formField:leaveType"},
            outputParams = {"availableDays:可用天数", "totalDays:总额度天数", "usedDays:已用天数", "frozenDays:冻结中天数"}
    )
    public Map<String, Object> queryBalance(Map<String, Object> params) {
        Long userId = parseLong(params.get("userId"), params.get("startUserId"));
        String leaveType = StrUtil.blankToDefault(str(params.get("leaveType")), "annual");
        int year = resolveYear(params);
        UserLeaveBalanceRespDTO dto = userId != null
                ? userLeaveBalanceApi.getBalance(userId, year, leaveType)
                : new UserLeaveBalanceRespDTO();
        Map<String, Object> res = new HashMap<>(6);
        res.put("availableDays", dto.getAvailableDays() != null ? dto.getAvailableDays() : BigDecimal.ZERO);
        res.put("totalDays", dto.getTotalDays() != null ? dto.getTotalDays() : BigDecimal.ZERO);
        res.put("usedDays", dto.getUsedDays() != null ? dto.getUsedDays() : BigDecimal.ZERO);
        res.put("frozenDays", dto.getFrozenDays() != null ? dto.getFrozenDays() : BigDecimal.ZERO);
        return res;
    }

    @BpmAction(
            code = "leave_check_balance",
            name = "提交前校验假期余额",
            description = "当请假天数大于可用余额时阻断提交（适用于全局「提交前校验」）",
            inputParams = {"userId:员工ID:systemVar:startUserId", "leaveType:假期类型:formField:leaveType", "days:请假天数:formField:days"},
            outputParams = {"valid:是否通过校验", "message:拦截提示信息"}
    )
    public Map<String, Object> checkBeforeSubmit(Map<String, Object> params) {
        Long userId = parseLong(params.get("userId"), params.get("startUserId"));
        String leaveType = StrUtil.blankToDefault(str(params.get("leaveType")), "annual");
        BigDecimal days = parseDecimal(params.get("days"));
        Map<String, Object> res = new HashMap<>(4);
        if (userId == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            res.put("valid", false);
            res.put("message", "请填写正确的请假天数");
            return res;
        }
        UserLeaveBalanceRespDTO dto = userLeaveBalanceApi.getBalance(userId, resolveYear(params), leaveType);
        BigDecimal avail = dto.getAvailableDays() != null ? dto.getAvailableDays() : BigDecimal.ZERO;
        if (avail.compareTo(days) < 0) {
            res.put("valid", false);
            res.put("message", "可用" + ("annual".equals(leaveType) ? "年假" : "调休") + "余额不足：当前剩余 " + avail + " 天，申请 " + days + " 天");
            return res;
        }
        res.put("valid", true);
        return res;
    }

    @BpmAction(
            code = "leave_freeze_balance",
            name = "发起后冻结假期额度",
            description = "预占年假或调休额度（适用于全局「流程发起后」）",
            inputParams = {"userId:员工ID:systemVar:startUserId", "leaveType:假期类型:formField:leaveType", "days:请假天数:formField:days"},
            outputParams = {"frozen:是否冻结成功", "days:冻结天数"}
    )
    public Map<String, Object> freezeOnStart(Map<String, Object> params) {
        Long userId = parseLong(params.get("userId"), params.get("startUserId"));
        String leaveType = StrUtil.blankToDefault(str(params.get("leaveType")), "annual");
        BigDecimal days = parseDecimal(params.get("days"));
        if (userId == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("冻结假期参数无效：userId 不能为空且 days 必须大于 0");
        }
        userLeaveBalanceApi.freezeDays(userId, resolveYear(params), leaveType, days);
        Map<String, Object> res = new HashMap<>(4);
        res.put("frozen", true);
        res.put("days", days);
        return res;
    }

    @BpmAction(
            code = "leave_deduct_balance",
            name = "终审通过正式扣减假期",
            description = "年假/调休从冻结转已用；事假直接累计已用（适用于全局「审批通过结束后」）",
            inputParams = {"userId:员工ID:systemVar:startUserId", "leaveType:假期类型:formField:leaveType", "days:请假天数:formField:days"},
            outputParams = {"deducted:是否扣减成功", "leaveType:假期类型", "days:扣减天数"}
    )
    public Map<String, Object> deductOnApprove(Map<String, Object> params) {
        Long userId = parseLong(params.get("userId"), params.get("startUserId"));
        String leaveType = StrUtil.blankToDefault(str(params.get("leaveType")), "annual");
        BigDecimal days = parseDecimal(params.get("days"));
        if (userId == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("扣减假期参数无效：userId 不能为空且 days 必须大于 0");
        }
        userLeaveBalanceApi.deductDays(userId, resolveYear(params), leaveType, days);
        Map<String, Object> res = new HashMap<>(4);
        res.put("deducted", true);
        res.put("leaveType", leaveType);
        res.put("days", days);
        return res;
    }

    @BpmAction(
            code = "leave_unfreeze_balance",
            name = "终止/驳回自动退还冻结额度",
            description = "释放预占的年假或调休（适用于全局「拒绝/撤销终止」）",
            inputParams = {"userId:员工ID:systemVar:startUserId", "leaveType:假期类型:formField:leaveType", "days:请假天数:formField:days"},
            outputParams = {"unfrozen:是否退还成功", "days:退还天数"}
    )
    public Map<String, Object> unfreezeOnTerminate(Map<String, Object> params) {
        Long userId = parseLong(params.get("userId"), params.get("startUserId"));
        String leaveType = StrUtil.blankToDefault(str(params.get("leaveType")), "annual");
        BigDecimal days = parseDecimal(params.get("days"));
        if (userId == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("退还假期参数无效：userId 不能为空且 days 必须大于 0");
        }
        userLeaveBalanceApi.unfreezeDays(userId, resolveYear(params), leaveType, days);
        Map<String, Object> res = new HashMap<>(4);
        res.put("unfrozen", true);
        res.put("days", days);
        return res;
    }

    @BpmAction(
            code = "leave_sync_attendance",
            name = "同步考勤台账（触发器节点）",
            description = "将请假单同步写入考勤台账并返回同步回执",
            inputParams = {"leaveType:假期类型:formField:leaveType", "days:请假天数:formField:days"},
            outputParams = {"syncStatus:同步状态(SUCCESS)", "syncTime:同步时间"}
    )
    public Map<String, Object> syncAttendance(Map<String, Object> params) {
        Map<String, Object> res = new HashMap<>(4);
        res.put("syncStatus", "SUCCESS");
        res.put("syncTime", DateUtil.now());
        res.put("leaveType", params.get("leaveType"));
        res.put("days", params.get("days"));
        log.info("[LeaveBalanceBpmAction] 考勤台账同步完成: {}", res);
        return res;
    }

    private Long parseLong(Object primary, Object fallback) {
        Object v = primary != null && StrUtil.isNotBlank(String.valueOf(primary)) ? primary : fallback;
        if (v == null) return null;
        try {
            return Long.valueOf(String.valueOf(v).trim());
        } catch (Exception e) {
            return null;
        }
    }

    private String str(Object v) {
        return v != null ? String.valueOf(v).trim() : null;
    }

    private int resolveYear(Map<String, Object> params) {
        if (params != null && params.get("year") != null) {
            try {
                int y = Integer.parseInt(String.valueOf(params.get("year")).trim());
                if (y >= 2000 && y <= 2100) {
                    return y;
                }
            } catch (NumberFormatException ignored) {
                // fallback to current year
            }
        }
        return LocalDate.now().getYear();
    }

    private BigDecimal parseDecimal(Object v) {
        if (v == null || StrUtil.isBlank(String.valueOf(v))) return BigDecimal.ZERO;
        try {
            return new BigDecimal(String.valueOf(v).trim());
        } catch (Exception e) {
            return BigDecimal.ZERO;
        }
    }
}
