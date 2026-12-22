import request from '@/config/axios'

export interface TenantVO {
  id: number
  name: string
  contactName: string
  contactUserName: string
  contactMobile: string
  status: number
  website: string
  packageId: number
  username: string
  password: string
  expireTime: Date
  accountCount: number
  createTime: Date
}

export interface TenantPageReqVO extends PageParam {
  name?: string
  contactName?: string
  contactMobile?: string
  status?: number
  createTime?: Date[]
}

export interface TenantExportReqVO {
  name?: string
  contactName?: string
  contactMobile?: string
  status?: number
  createTime?: Date[]
}

// 查询租户列表
export const getTenantPage = (params: TenantPageReqVO) => {
  return request.get({ url: '/system/tenant/page', params })
}

// 查询租户详情
export const getTenant = (id: number) => {
  return request.get({ url: '/system/tenant/get?id=' + id })
}

// 新增租户
export const createTenant = (data: TenantVO) => {
  return request.post({ url: '/system/tenant/create', data })
}

// 修改租户
export const updateTenant = (data: TenantVO) => {
  return request.put({ url: '/system/tenant/update', data })
}

// 删除租户
export const deleteTenant = (id: number) => {
  return request.delete({ url: '/system/tenant/delete?id=' + id })
}

// 重置租户超管密码
export const resetTenantAdminPassword = (id: number, password: string) => {
  return request.put({ url: '/system/tenant/reset-admin-password', data: { id, password } })
}

// 导出租户
export const exportTenant = (params: TenantExportReqVO) => {
  return request.download({ url: '/system/tenant/export-excel', params })
}

// 租户精简信息 VO
export interface TenantSimpleVO {
  id: number
  name: string
}

// 获得租户精简列表（用于下拉筛选）
export const getTenantSimpleList = () => {
  return request.get({ url: '/system/tenant/simple-list' })
}

// 获取指定租户的自定义登录与风格配置
export const getTenantScopedLoginConfig = (id: number) => {
  return request.get({ url: '/system/tenant/login-config/get?id=' + id })
}

// 更新指定租户的自定义登录与风格配置（可选同步更新绑定域名）
export const updateTenantScopedLoginConfig = (
  id: number,
  loginConfig: any,
  website?: string,
  updateWebsite = false
) => {
  return request.put({
    url: '/system/tenant/login-config/update',
    data: { id, loginConfig, website, updateWebsite }
  })
}
