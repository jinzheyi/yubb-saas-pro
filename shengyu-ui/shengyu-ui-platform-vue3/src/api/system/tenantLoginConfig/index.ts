import request from '@/config/axios'

export interface TenantLoginConfigVO {
  primaryLoginMode: 'email' | 'mobile'
  enableEmailLogin: boolean
  enableSmsLogin: boolean
  enableQrLogin: boolean
  enableSocialLogin: boolean
  resetPasswordMode: 'email' | 'mobile'
  registerMode: 'email' | 'mobile'
}

export const getTenantLoginConfig = () => {
  return request.get<TenantLoginConfigVO>({ url: '/system/tenant-login-config/get' })
}

export const updateTenantLoginConfig = (data: TenantLoginConfigVO) => {
  return request.put({ url: '/system/tenant-login-config/update', data })
}
