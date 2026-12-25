package com.shengyu.module.platform.service.auth;

import com.shengyu.module.platform.controller.platform.auth.vo.*;
import com.shengyu.module.platform.dal.dataobject.user.PlatformUserDO;

import jakarta.validation.Valid;

/**
 * 管理后台的认证 Service 接口
 *
 * 提供用户的登录、登出的能力
 *
 * @author 圣钰科技
 */
public interface PlatformAuthService {

    /**
     * 验证账号 + 密码。如果通过，则返回用户
     *
     * @param username 账号
     * @param password 密码
     * @return 用户
     */
    PlatformUserDO authenticate(String username, String password);

    /**
     * 获取平台端自身登录安全配置（platform_config）
     *
     * @return 登录配置
     */
    com.shengyu.module.platform.controller.platform.auth.TenantLoginConfigController.PlatformLoginConfigVO getPlatformLoginConfig();

    /**
     * 账号登录
     *
     * @param reqVO 登录信息
     * @return 登录结果
     */
    AuthLoginRespVO login(@Valid AuthLoginReqVO reqVO);

    /**
     * 基于 token 退出登录
     *
     * @param token token
     * @param logType 登出类型
     */
    void logout(String token, Integer logType);

    /**
     * 短信验证码发送
     *
     * @param reqVO 发送请求
     */
    void sendSmsCode(AuthSmsSendReqVO reqVO);

    /**
     * 短信登录
     *
     * @param reqVO 登录信息
     * @return 登录结果
     */
    AuthLoginRespVO smsLogin(AuthSmsLoginReqVO reqVO) ;

    /**
     * 社交快捷登录，使用 code 授权码
     *
     * @param reqVO 登录信息
     * @return 登录结果
     */
    AuthLoginRespVO socialLogin(@Valid AuthSocialLoginReqVO reqVO);

    /**
     * 刷新访问令牌
     *
     * @param refreshToken 刷新令牌
     * @return 登录结果
     */
    AuthLoginRespVO refreshToken(String refreshToken);

    /**
     * 发送平台账号找回密码邮箱验证码
     *
     * @param email 邮箱地址
     */
    void sendResetPasswordEmailCode(String email);

    /**
     * 通过邮箱验证码重置平台账号密码
     *
     * @param email 邮箱地址
     * @param code 验证码
     * @param password 新密码
     */
    void resetPasswordByEmail(String email, String code, String password);

    /**
     * 通过手机短信验证码重置平台账号密码
     *
     * @param mobile 手机号
     * @param code 验证码
     * @param password 新密码
     */
    void resetPasswordByMobile(String mobile, String code, String password);

}
