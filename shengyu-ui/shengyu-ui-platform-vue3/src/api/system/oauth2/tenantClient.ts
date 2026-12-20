import request from '@/config/axios'

// 租户级 OAuth2 客户端覆盖配置 VO
export interface TenantOAuth2ClientVO {
  id?: number
  tenantId: number
  clientId: string // tenant：租户 PC；tenant_im_uniappx：租户 IM 移动端
  secret?: string // 空 = 沿用全局
  name?: string
  status: number // 0 开启 1 停用
  accessTokenValiditySeconds: number
  refreshTokenValiditySeconds: number
  redirectUris?: string[] // 空 = 沿用全局
  createTime?: Date
}

// 获得租户的客户端覆盖配置列表
export const getTenantOAuth2ClientListByTenantId = (tenantId: number) => {
  return request.get({ url: '/system/tenant-oauth2-client/list-by-tenant?tenantId=' + tenantId })
}

// 保存租户客户端覆盖配置（存在则更新）
export const saveTenantOAuth2Client = (data: TenantOAuth2ClientVO) => {
  return request.post({ url: '/system/tenant-oauth2-client/save', data })
}

// 删除租户客户端覆盖配置（删除后回退全局默认）
export const deleteTenantOAuth2Client = (id: number) => {
  return request.delete({ url: '/system/tenant-oauth2-client/delete?id=' + id })
}
