package com.shengyu.module.platform.controller.platform.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;
import org.hibernate.validator.constraints.Length;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotEmpty;

@Schema(description = "平台端 - 忘记密码重置 Request VO")
@Data
public class AuthResetPasswordReqVO {

    @Schema(description = "邮箱地址（与手机号二选一）", example = "admin@shengyukj.top")
    @Email(message = "邮箱格式不正确")
    private String email;

    @Schema(description = "手机号（与邮箱二选一）", example = "15601691300")
    private String mobile;

    @Schema(description = "验证码", requiredMode = Schema.RequiredMode.REQUIRED, example = "123456")
    @NotEmpty(message = "验证码不能为空")
    private String code;

    @Schema(description = "新密码", requiredMode = Schema.RequiredMode.REQUIRED, example = "Admin@123456")
    @NotEmpty(message = "新密码不能为空")
    @Length(min = 4, max = 32, message = "密码长度需在 4-32 位之间")
    private String password;

}
