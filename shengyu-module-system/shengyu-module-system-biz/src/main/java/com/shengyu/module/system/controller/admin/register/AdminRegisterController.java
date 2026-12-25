package com.shengyu.module.system.controller.admin.register;

import static com.shengyu.framework.common.pojo.CommonResult.success;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.operatelog.core.annotations.OperateLog;
import com.shengyu.module.system.controller.app.register.vo.AppEmailCodeSendReqVO;
import com.shengyu.module.system.controller.app.register.vo.AppRegisterResultRespVO;
import com.shengyu.module.system.controller.app.register.vo.AppTrialTenantRegisterReqVO;
import com.shengyu.module.system.service.register.AppEmailVerificationService;
import com.shengyu.module.system.service.register.AppRegisterService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.annotation.security.PermitAll;
import jakarta.validation.Valid;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 租户管理端 - 自助注册并创建体验企业
 */
@Tag(name = "管理后台 - 企业自助注册")
@RestController
@RequestMapping("/system/register")
@Validated
public class AdminRegisterController {

    @Resource
    private AppRegisterService appRegisterService;
    @Resource
    private AppEmailVerificationService appEmailVerificationService;

    @PostMapping("/send-email-code")
    @PermitAll
    @Operation(summary = "发送注册企业邮箱验证码")
    @OperateLog(enable = false)
    public CommonResult<Boolean> sendEmailCode(@RequestBody @Valid AppEmailCodeSendReqVO reqVO) {
        appEmailVerificationService.sendCode(reqVO.getEmail());
        return success(true);
    }

    @PostMapping("/tenant")
    @PermitAll
    @Operation(summary = "邮箱注册并创建企业")
    @OperateLog(enable = false)
    public CommonResult<AppRegisterResultRespVO> registerTenant(@RequestBody @Valid AppTrialTenantRegisterReqVO reqVO) {
        if (reqVO.getDeviceType() == null) {
            reqVO.setDeviceType(1);
        }
        if (StrUtil.isBlank(reqVO.getDeviceId())) {
            reqVO.setDeviceId("web-admin");
        }
        if (StrUtil.isBlank(reqVO.getClientVersion())) {
            reqVO.setClientVersion("2.0.0");
        }
        return success(appRegisterService.registerTenant(reqVO));
    }

}
