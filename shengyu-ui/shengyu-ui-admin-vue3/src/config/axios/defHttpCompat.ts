import request from '@/config/axios'

/**
 * 兼容 cxkj-pms-admin-web defHttp.request(...) 调用风格的轻量适配层
 */
export const defHttp = {
  request(config: { url: string; method?: string; data?: any; params?: any; headers?: any }) {
    const method = (config.method || 'GET').toUpperCase()
    if (method === 'GET') {
      return request.get({ url: config.url, params: config.params, headers: config.headers })
    }
    if (method === 'DELETE') {
      return request.delete({ url: config.url, params: config.params, data: config.data, headers: config.headers })
    }
    if (method === 'PUT') {
      return request.put({ url: config.url, params: config.params, data: config.data, headers: config.headers })
    }
    return request.post({ url: config.url, params: config.params, data: config.data, headers: config.headers })
  },
  get(config: { url: string; params?: any; headers?: any }) {
    return request.get({ url: config.url, params: config.params, headers: config.headers })
  },
  post(config: { url: string; params?: any; data?: any; headers?: any }) {
    return request.post({ url: config.url, params: config.params, data: config.data, headers: config.headers })
  },
  put(config: { url: string; params?: any; data?: any; headers?: any }) {
    return request.put({ url: config.url, params: config.params, data: config.data, headers: config.headers })
  },
  delete(config: { url: string; params?: any; data?: any; headers?: any }) {
    return request.delete({ url: config.url, params: config.params, data: config.data, headers: config.headers })
  }
}
