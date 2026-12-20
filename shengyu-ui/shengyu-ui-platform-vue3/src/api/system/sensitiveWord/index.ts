import request from '@/config/axios'

export interface SensitiveWordVO {
  id: number
  name: string
  status: number
  description: string
  tags: string[]
  syncStatus?: number
  createTime?: Date
}

// 查询敏感词列表（平台主数据）
export const getSensitiveWordPage = (params: PageParam) => {
  return request.get({ url: '/system/sensitive-word/page', params })
}

// 查询敏感词详情
export const getSensitiveWord = (id: number) => {
  return request.get({ url: '/system/sensitive-word/get?id=' + id })
}

// 新增敏感词（可选立即同步到租户）
export const createSensitiveWord = (data: SensitiveWordVO & { sync?: boolean }) => {
  return request.post({ url: '/system/sensitive-word/create', data })
}

// 修改敏感词（已同步的自动重新同步）
export const updateSensitiveWord = (data: SensitiveWordVO) => {
  return request.put({ url: '/system/sensitive-word/update', data })
}

// 删除敏感词（已同步的自动从租户移除）
export const deleteSensitiveWord = (id: number) => {
  return request.delete({ url: '/system/sensitive-word/delete?id=' + id })
}

// 获取所有敏感词的标签数组（平台主数据去重）
export const getSensitiveWordTagList = () => {
  return request.get({ url: '/system/sensitive-word/tag-list' })
}

// 批量同步到全部租户
export const syncSensitiveWordBatch = (ids: number[]) => {
  return request.put({ url: '/system/sensitive-word/sync-batch', data: { ids } })
}

// 批量取消同步（移除租户侧内置副本）
export const unsyncSensitiveWordBatch = (ids: number[]) => {
  return request.put({ url: '/system/sensitive-word/unsync-batch', data: { ids } })
}
