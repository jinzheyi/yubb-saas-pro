import request from '@/config/axios'

export interface PlugAppBuyVO {
  id: number
  durationType: number // 订阅时长：0 半年 1 一年 2 长期
  note?: string
}

export interface PlugAppVO {
  id: number
  name: string
  outline: string
  appSn?: string
  status: number
  enable?: number
  mainPic: string
  description?: string
  version?: string
  category?: string
  priceHalfYear?: number // 单位：分，空 = 不提供
  priceYear?: number
  pricePermanent?: number
  purchased?: boolean // 当前租户是否已拥有（续订入口判断）
  ordering?: boolean // 是否存在待审核订单
  createTime?: string | Date
}

// 查询插件应用列表
export const getPlugAppPage = async (params: PageParam) => {
  return await request.get({ url: '/tenant/plug-app/page', params })
}

// 查询插件应用详情
export const getPlugApp = async (id: number) => {
  return await request.get({ url: '/tenant/plug-app/get?id=' + id })
}

// 购买/续订插件应用
export const plugAppBuy = async (data: PlugAppBuyVO) => {
  return await request.post({ url: '/tenant/plug-app/buy', data })
}
