import request from '@/config/axios'

export interface SocialClientVO {
  id?: number
  tenantId?: number
  name: string
  socialType: number
  userType: number
  clientId: string
  clientSecret: string
  agentId?: string
  status: number
}

// 查询社交客户端列表
export const getSocialClientPage = async (params) => {
  return await request.get({ url: `/system/social-client/page`, params })
}

// 查询社交客户端详情
export const getSocialClient = async (id: number) => {
  return await request.get({ url: `/system/social-client/get?id=` + id })
}

// 新增社交客户端
export const createSocialClient = async (data: SocialClientVO) => {
  return await request.post({ url: `/system/social-client/create`, data })
}

// 修改社交客户端
export const updateSocialClient = async (data: SocialClientVO) => {
  return await request.put({ url: `/system/social-client/update`, data })
}

// 删除社交客户端
export const deleteSocialClient = async (id: number) => {
  return await request.delete({ url: `/system/social-client/delete?id=` + id })
}

// 查询指定租户的独立社交客户端覆盖配置列表
export const getTenantSocialClientList = async (tenantId: number | string) => {
  return await request.get<SocialClientVO[]>({
    url: `/system/social-client/list-by-tenant`,
    params: { tenantId }
  })
}

// 保存租户独立社交客户端覆盖配置（存在则更新）
export const saveTenantSocialClient = async (data: SocialClientVO) => {
  return await request.post<number>({
    url: `/system/social-client/save-tenant-client`,
    data
  })
}

// 删除租户独立社交客户端覆盖配置（删除后回退平台全局默认）
export const deleteTenantSocialClient = async (id: number) => {
  return await request.delete<boolean>({
    url: `/system/social-client/delete-tenant-client`,
    params: { id }
  })
}
