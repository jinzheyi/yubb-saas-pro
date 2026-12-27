package com.shengyu.module.system.controller.admin.user;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import com.shengyu.module.system.service.user.UserLeaveBalanceService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@Tag(name = "管理后台 - 用户假期余额")
@RestController
@RequestMapping("/system/leave-balance")
public class UserLeaveBalanceController {

    @Resource
    private UserLeaveBalanceService userLeaveBalanceService;

    @Operation(summary = "查询当前用户假期余额列表")
    @GetMapping("/my")
    public CommonResult<List<UserLeaveBalanceRespDTO>> myBalances(
            @RequestParam(value = "year", required = false) Integer year) {
        return CommonResult.success(userLeaveBalanceService.listUserBalances(SecurityFrameworkUtils.getLoginUserId(), year));
    }

    @Operation(summary = "管理员查询指定用户假期余额列表")
    @GetMapping("/user-list")
    @PreAuthorize("@ss.hasPermission('system:user:query')")
    public CommonResult<List<UserLeaveBalanceRespDTO>> userBalances(
            @RequestParam("userId") Long userId,
            @RequestParam(value = "year", required = false) Integer year) {
        return CommonResult.success(userLeaveBalanceService.listUserBalances(userId, year));
    }

    @Operation(summary = "管理员保存/初始化用户假期总额度")
    @PostMapping("/save")
    @PreAuthorize("@ss.hasPermission('system:user:update')")
    public CommonResult<Boolean> saveBalance(@RequestBody Map<String, Object> body) {
        Long userId = body.get("userId") != null ? Long.valueOf(String.valueOf(body.get("userId"))) : null;
        Integer year = body.get("leaveYear") != null ? Integer.valueOf(String.valueOf(body.get("leaveYear"))) : null;
        String leaveType = body.get("leaveType") != null ? String.valueOf(body.get("leaveType")) : null;
        BigDecimal totalDays = body.get("totalDays") != null ? new BigDecimal(String.valueOf(body.get("totalDays"))) : BigDecimal.ZERO;
        userLeaveBalanceService.saveBalance(userId, year, leaveType, totalDays);
        return CommonResult.success(true);
    }
}
