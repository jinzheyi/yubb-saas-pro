import request from '@/config/axios'

// 获得地区树
export const getAreaTree = async () => {
  return await request.get({ url: '/system/area/tree' })
}

// 新增地区节点
export const createArea = (data: AreaSaveVO) => {
  return request.post({ url: '/system/area/create', data })
}

// 修改地区名称
export const updateArea = (data: AreaSaveVO) => {
  return request.put({ url: '/system/area/update', data })
}

// 删除地区节点
export const deleteArea = (id: number) => {
  return request.delete({ url: '/system/area/delete?id=' + id })
}

// 地区新增/修改 VO
export interface AreaSaveVO {
  id?: number // 修改时必传
  parentId?: number // 新增时必传
  name: string
}
