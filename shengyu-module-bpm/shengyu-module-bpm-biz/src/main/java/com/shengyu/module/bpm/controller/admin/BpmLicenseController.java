package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.bpm.core.license.BpmLicenseGuard;
import com.shengyu.framework.bpm.core.license.BpmLicenseInfo;
import com.shengyu.framework.common.pojo.CommonResult;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * BPM 商业授权状态查询接口（只读，供后台展示授权版本、到期时间与解锁特性）。
 *
 * @author 圣钰科技
 */
@Tag(name = "管理后台 - BPM 授权信息")
@RestController
@RequestMapping("/bpm/license")
public class BpmLicenseController {

    @Operation(summary = "获取当前 BPM 引擎授权状态")
    @GetMapping("/info")
    public CommonResult<BpmLicenseInfo> getLicenseInfo() {
        return CommonResult.success(BpmLicenseGuard.getCurrentInfo());
    }
}
