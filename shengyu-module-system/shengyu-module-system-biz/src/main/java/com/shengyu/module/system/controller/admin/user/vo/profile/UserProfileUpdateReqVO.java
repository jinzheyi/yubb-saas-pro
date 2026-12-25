package com.shengyu.module.system.controller.admin.user.vo.profile;

import com.shengyu.framework.common.validation.Mobile;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;
import org.hibernate.validator.constraints.Length;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;


@Schema(description = "管理后台 - 用户个人信息更新 Request VO")
@Data
public class UserProfileUpdateReqVO {

    @Schema(description = "用户昵称", requiredMode = Schema.RequiredMode.REQUIRED, example = "圣钰")
    @Size(max = 30, message = "{validation.user.nickname.max}")
    private String nickname;

//    @Schema(description = "用户账号邮箱", example = "jin_zheyicn@qq.com")
//    @Email(message = "邮箱格式不正确")
//    @Size(max = 50, message = "邮箱长度不能超过 50 个字符")
//    private String username;
//
//    @Schema(description = "手机号码", example = "15170435653")
//    @Mobile
//    private String mobile;

    @Schema(description = "用户性别，参见 SexEnum 枚举类", example = "1")
    private Integer sex;

}
