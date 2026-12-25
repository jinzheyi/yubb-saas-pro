package com.shengyu.module.platform.controller.platform.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotEmpty;

@Schema(description = "平台端 - 发送找回密码邮箱验证码 Request VO")
@Data
public class AuthResetPasswordEmailSendReqVO {

    @Schema(description = "邮箱地址", requiredMode = Schema.RequiredMode.REQUIRED, example = "admin@shengyukj.top")
    @NotEmpty(message = "邮箱不能为空")
    @Email(message = "邮箱格式不正确")
    private String email;

}
