import request from '@/config/axios'
import {getRefreshToken} from '@/utils/auth'
import type { UserLoginVO } from './types'

export interface SmsCodeVO {
  mobile: string
  scene: number
}

export interface SmsLoginVO {
  mobile: string
  code: string
}

/**
 * 跳转目标租户
 * @param id 租户id
 */
export const toTenant = (id: number) => {
  return request.post({
    url: '/system/auth/toTenant',
    data: {
      id
    }
  })
}

/**
 * 跳转目标部门（传 null 表示取消定位，恢复全部归属部门视角）
 * @param id 部门id
 */
export const toDept = (id: number | null) => {
  return request.post({
    url: '/system/auth/toDept',
    data: {
      id
    }
  })
}

// 登录
export const login = (data: UserLoginVO) => {
  return request.post({ url: '/system/auth/login', data })
}

// 刷新访问令牌
export const refreshToken = () => {
  return request.post({ url: '/system/auth/refresh-token?refreshToken=' + getRefreshToken() })
}

// 使用租户名，获得租户编号
export const getTenantIdByName = (name: string) => {
  return request.get({ url: '/system/tenant/get-id-by-name?name=' + name })
}

// 使用租户域名，获得租户信息
export const getTenantByWebsite = (website: string) => {
  return request.get({ url: '/system/tenant/get-by-website?website=' + website })
}

// 发送企业自助注册邮箱验证码
export const sendRegisterEmailCode = (email: string) => {
  return request.post({ url: '/system/register/send-email-code', data: { email } })
}

// 邮箱验证码自助注册并创建企业
export const registerTenant = (data: {
  username: string
  emailCode: string
  nickname: string
  tenantName: string
  mobile?: string
  deviceType?: number
  deviceId?: string
  clientVersion?: string
}) => {
  return request.post({ url: '/system/register/tenant', data })
}

// 登出
export const loginOut = () => {
  return request.post({ url: '/system/auth/logout' })
}

// 获取用户权限信息
export const getInfo = () => {
  return request.get({ url: '/system/auth/get-permission-info' })
}

//获取登录验证码
export const sendSmsCode = (data: SmsCodeVO) => {
  return request.post({ url: '/system/auth/send-sms-code', data })
}

// 短信验证码登录
export const smsLogin = (data: SmsLoginVO) => {
  return request.post({ url: '/system/auth/sms-login', data })
}

// 获取租户登录方式与风格动态配置（支持按 tenantId 或 website 匹配）
export const getLoginConfig = (params?: { tenantId?: string | number; website?: string }) => {
  return request.get({ url: '/system/auth/login-config', params })
}

// 发送忘记密码邮箱验证码
export const sendResetEmailCode = (email: string) => {
  return request.post({ url: '/system/auth/send-reset-email-code', data: { email } })
}

// 忘记密码重置（支持邮箱或手机验证码）
export const resetPassword = (data: {
  email?: string
  mobile?: string
  code: string
  password: string
}) => {
  return request.post({ url: '/system/auth/reset-password', data })
}

// 社交快捷登录，使用 code 授权码
export function socialLogin(type: string, code: string, state: string) {
  return request.post({
    url: '/system/auth/social-login',
    data: {
      type,
      code,
      state
    }
  })
}

// 社交授权的跳转
export const socialAuthRedirect = (type: number, redirectUri: string) => {
  return request.get({
    url: '/system/auth/social-auth-redirect?type=' + type + '&redirectUri=' + redirectUri
  })
}

// 扫码登录：生成二维码
export const generateQrCode = () => {
  return request.post({ url: '/system/auth/qr/generate' })
}

// 扫码登录：轮询二维码状态
export const pollQrCode = (qrId: string, qrSecret: string) => {
  return request.get({
    url: '/system/auth/qr/poll',
    params: { qrId, qrSecret }
  })
}

// 扫码登录：凭一次性 ticket 换取登录令牌
export const exchangeQrLogin = (data: { qrId: string; qrSecret: string; ticket: string }) => {
  return request.post({ url: '/system/auth/qr/exchange', data })
}
// 获取验证图片以及 token
export const getCode = (data) => {
  return request.postOriginal({ url: 'system/captcha/get', data })
}

// 滑动或者点选验证
export const reqCheck = (data) => {
  return request.postOriginal({ url: 'system/captcha/check', data })
}
