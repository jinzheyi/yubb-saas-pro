package com.shengyu.module.system.controller.admin.social;

import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.platform.api.social.TenantSocialUserApi;
import com.shengyu.module.platform.api.social.dto.SocialUserBindReqDTO;
import com.shengyu.module.platform.api.social.dto.SocialUserUnbindReqDTO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.service.user.AdminUserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import static com.shengyu.framework.common.pojo.CommonResult.success;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;

@Tag(name = "管理后台 - 租户社交用户绑定")
@RestController
@RequestMapping("/system/social-user")
@Validated
public class SocialUserController {

    @Resource
    private TenantSocialUserApi socialUserApi;
    @Resource
    private AdminUserService userService;

    @PostMapping("/bind")
    @Operation(summary = "社交绑定，使用 code 授权码")
    public CommonResult<Boolean> socialBind(@RequestBody @Valid SocialUserBindReqVO reqVO) {
        UserRespVO user = userService.getUser(getLoginUserId());
        if (user == null || user.getSaasUserId() == null) {
            throw com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0(400, "当前用户信息异常，无法绑定社交账号");
        }
        SocialUserBindReqDTO reqDTO = new SocialUserBindReqDTO()
                .setUserId(user.getSaasUserId())
                .setUserType(UserTypeEnum.ADMIN.getValue())
                .setSocialType(reqVO.getType())
                .setCode(reqVO.getCode())
                .setState(reqVO.getState());
        socialUserApi.bindSocialUser(reqDTO);
        return success(true);
    }

    @DeleteMapping("/unbind")
    @Operation(summary = "取消社交绑定")
    public CommonResult<Boolean> socialUnbind(@RequestBody @Valid SocialUserUnbindReqVO reqVO) {
        UserRespVO user = userService.getUser(getLoginUserId());
        if (user == null || user.getSaasUserId() == null) {
            throw com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0(400, "当前用户信息异常，无法解绑社交账号");
        }
        SocialUserUnbindReqDTO reqDTO = new SocialUserUnbindReqDTO()
                .setUserId(user.getSaasUserId())
                .setUserType(UserTypeEnum.ADMIN.getValue())
                .setSocialType(reqVO.getType())
                .setOpenid(reqVO.getOpenid());
        socialUserApi.unbindSocialUser(reqDTO);
        return success(true);
    }

    @Data
    public static class SocialUserBindReqVO {
        @NotNull(message = "社交平台的类型不能为空")
        private Integer type;
        @NotEmpty(message = "授权码不能为空")
        private String code;
        @NotEmpty(message = "state 不能为空")
        private String state;
    }

    @Data
    public static class SocialUserUnbindReqVO {
        @NotNull(message = "社交平台的类型不能为空")
        private Integer type;
        @NotEmpty(message = "社交用户的 openid 不能为空")
        private String openid;
    }

}
