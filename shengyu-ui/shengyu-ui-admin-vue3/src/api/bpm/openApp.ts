import { defHttp } from '@/config/axios/defHttpCompat'

export interface OpenAppVO {
  id?: number
  name: string
  status?: number
  scopes?: string
  allowedIps?: string
  expireTime?: string
  remark?: string
  appKey?: string
  appSecret?: string
}

const api = {
  page: '/bpm/open-app/page',
  save: '/bpm/open-app/save',
  update: '/bpm/open-app/update',
  resetSecret: '/bpm/open-app/reset-secret',
  delete: '/bpm/open-app/delete'
}

export function pageOpenAppApi(params: any) {
  return defHttp.post({ url: api.page, params })
}

export function saveOpenAppApi(data: OpenAppVO) {
  return defHttp.post({ url: api.save, data })
}

export function updateOpenAppApi(data: OpenAppVO) {
  return defHttp.post({ url: api.update, data })
}

export function resetOpenAppSecretApi(id: number | string) {
  return defHttp.post({ url: api.resetSecret, params: { id } })
}

export function deleteOpenAppApi(id: number | string) {
  return defHttp.post({ url: api.delete, params: { id } })
}
