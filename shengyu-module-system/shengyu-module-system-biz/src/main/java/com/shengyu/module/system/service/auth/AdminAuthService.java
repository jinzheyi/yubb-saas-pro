package com.shengyu.module.system.service.auth;

import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSmsSendReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.AuthSocialLoginReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.TenantLoginConfigRespVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToDeptReqVO;
import com.shengyu.module.system.controller.admin.auth.vo.ToTenantReqVO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import jakarta.validation.Valid;

/**
 * 管理后台的认证 Service 接口
 *
 * 提供用户的登录、登出的能力
 *
 * @author 圣钰科技
 */
public interface AdminAuthService {

    /**
     * 验证账号 + 密码。如果通过，则返回用户
     *
     * @param username 账号
     * @param password 密码
     * @return 用户
     */
    AdminUserDO authenticate(String username, String password);

    /**
     * 账号登录
     *
     * @param reqVO 登录信息
     * @return 登录结果
     */
    AuthLoginRespVO login(@Valid AuthLoginReqVO reqVO);

    /**
     * App 账号登录。
     *
     * App 端不受 Web 管理端图形验证码开关影响，账号密码认证和 Token 创建逻辑保持一致。
     *
     * @param reqVO 登录信息
     * @return 登录结果
     */
    AuthLoginRespVO appLogin(@Valid AuthLoginReqVO reqVO);

    /**
     * 基于 SaaS 用户编号签发指定租户（或默认租户）的登录令牌（用于扫码登录等受信任流程）
     *
     * @param saasUserId     SaaS 全局用户编号
     * @param targetTenantId 目标租户编号，可为 null（使用默认/首个可用租户）
     * @param logType        登录日志类型
     * @return 登录结果
     */
    AuthLoginRespVO loginBySaasUserId(Long saasUserId, Long targetTenantId, LoginLogTypeEnum logType);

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
     * 忘记密码重置（基于手机验证码）
     *
     * @param mobile   手机号
     * @param code     短信验证码
     * @param password 新密码
     */
    void resetPassword(String mobile, String code, String password);

    /**
     * 发送忘记密码邮箱验证码
     *
     * @param email 邮箱账号
     */
    void sendResetEmailCode(String email);

    /**
     * 忘记密码重置（基于邮箱验证码）
     *
     * @param email    邮箱账号
     * @param code     邮箱验证码
     * @param password 新密码
     */
    void resetPasswordByEmail(String email, String code, String password);

    /**
     * 获取平台端动态配置的租户登录方式（全局默认）
     *
     * @return 登录方式配置
     */
    TenantLoginConfigRespVO getTenantLoginConfig();

    /**
     * 按租户编号或绑定域名获取租户登录方式、验证码开关与低代码风格配置
     *
     * @param tenantId 租户编号（可选）
     * @param website  当前访问域名（可选）
     * @return 生效的登录配置
     */
    TenantLoginConfigRespVO getTenantLoginConfig(Long tenantId, String website);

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
     * 切换目标租户
     *
     * @param reqVO 切换信息
     * @param token 原token
     * @return 切换结果
     */
    AuthLoginRespVO toTenant(@Valid ToTenantReqVO reqVO, String token);

    /**
     * 切换目标部门
     * @param reqVO
     * @return
     */
    ToDeptReqVO toDept(ToDeptReqVO reqVO);

}
