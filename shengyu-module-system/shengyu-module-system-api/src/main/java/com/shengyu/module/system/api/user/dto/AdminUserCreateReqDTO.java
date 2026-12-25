package com.shengyu.module.system.api.user.dto;

import com.shengyu.framework.common.validation.Mobile;
import lombok.Data;
import org.hibernate.validator.constraints.Length;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * 外部服务创建租户用户接口入参DTO
 *
 * @author 圣钰科技
 * @copyright: 版权所有 开源组织 gitee(https://gitee.com/jinzheyi)作者：朱述勇<br/>
 * GitHub(https://github.com/jinzheyi)作者：朱述勇 。
 * @since 2022/7/21 21:27
 */
@Data
public class AdminUserCreateReqDTO {

    @NotBlank(message = "用户账号不能为空")
    @Size(max = 50, message = "长度不能超过 50 个字符")
    private String username;

    @NotEmpty(message = "密码不能为空")
    @Length(min = 4, max = 50, message = "密码长度为 4-50 位")
    private String password;

    @Size(max = 30, message = "用户昵称长度不能超过30个字符")
    private String nickname;

    /**
     * 手机号码
     */
    @Mobile
    private String mobile;

    /**
     * 已创建/已校验的 SaaS 用户编号。
     */
    private Long saasUserId;

}
