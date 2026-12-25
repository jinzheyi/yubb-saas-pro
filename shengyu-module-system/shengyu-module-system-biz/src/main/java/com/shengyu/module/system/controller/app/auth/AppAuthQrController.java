package com.shengyu.module.system.controller.app.auth;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.system.controller.admin.auth.AuthQrController;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * App 端扫码登录 Web 端代理控制器
 *
 * 移动端统一使用 /app-api 前缀，因此在此暴露 /app-api/system/auth/qr/scan|confirm|cancel，
 * 并直接复用 {@link AuthQrController} 的核心实现（与 /admin-api/system/auth/qr/* 保持 100% 一致）。
 *
 * @author 圣钰科技
 */
@Tag(name = "移动端 - 扫码登录 Web 端")
@RestController
@RequestMapping("/system/auth/qr")
@Validated
public class AppAuthQrController {

    @Resource
    private AuthQrController authQrController;

    @PostMapping("/scan")
    @Operation(summary = "App 端扫描二维码，标记为已扫码")
    public CommonResult<AuthQrController.QrScanRespVO> scan(@RequestBody @Valid AuthQrController.QrIdReqVO reqVO) {
        return authQrController.scan(reqVO);
    }

    @PostMapping("/confirm")
    @Operation(summary = "App 端确认扫码登录")
    public CommonResult<Boolean> confirm(@RequestBody @Valid AuthQrController.QrConfirmReqVO reqVO) {
        return authQrController.confirm(reqVO);
    }

    @PostMapping("/cancel")
    @Operation(summary = "App 端取消扫码登录")
    public CommonResult<Boolean> cancel(@RequestBody @Valid AuthQrController.QrIdReqVO reqVO) {
        return authQrController.cancel(reqVO);
    }

}
