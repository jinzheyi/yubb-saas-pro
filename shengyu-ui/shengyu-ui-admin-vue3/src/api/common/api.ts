import request from '@/config/axios'

export const getDictItems = (dictType: string) => {
  return request.get({ url: '/system/dict-data/type', params: { type: dictType } })
}

export const uploadBackObj = (data: FormData) => {
  return request.upload({ url: '/infra/file/upload', data })
}

export const flInstance = (params: any) => {
  return request.get({ url: '/bpm/instance/get', params })
}
