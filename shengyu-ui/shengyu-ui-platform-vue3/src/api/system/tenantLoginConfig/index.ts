import request from '@/config/axios'

export interface PlatformLoginConfigVO {
  captchaEnable: boolean
}

export interface TenantLoginConfigVO {
  overrideGlobal?: boolean
  captchaEnable?: boolean
  primaryLoginMode: 'email' | 'mobile'
  enableEmailLogin: boolean
  enableSmsLogin: boolean
  enableQrLogin: boolean
  enableSocialLogin: boolean
  resetPasswordMode: 'email' | 'mobile'
  registerMode: 'email' | 'mobile'
  // 低代码登录页视觉风格
  customStyleEnable?: boolean
  layoutStyle?: 'classic-split' | 'centered-glass' | 'minimal-tech'
  systemTitle?: string
  logoUrl?: string
  backgroundUrl?: string
  backgroundColor?: string
  primaryColor?: string
  cardOpacity?: number
  cardBlur?: number
  welcomeTitle?: string
  welcomeSubtitle?: string
  footerText?: string
}

export const getTenantLoginConfig = () => {
  return request.get<TenantLoginConfigVO>({ url: '/system/tenant-login-config/get' })
}

export const updateTenantLoginConfig = (data: TenantLoginConfigVO) => {
  return request.put({ url: '/system/tenant-login-config/update', data })
}

export const getPlatformLoginConfig = () => {
  return request.get<PlatformLoginConfigVO>({ url: '/system/tenant-login-config/get-platform' })
}

export const updatePlatformLoginConfig = (data: PlatformLoginConfigVO) => {
  return request.put({ url: '/system/tenant-login-config/update-platform', data })
}
