import request from '@/config/axios'

export const getDictItems = (dictType: string) => {
  return request.get({ url: '/system/dict-data/type', params: { type: dictType } })
}

export const uploadBackObj = (data: FormData) => {
  return request.upload({ url: '/infra/file/upload', data })
}

export const flInstance = (instanceId: any) => {
  const id = typeof instanceId === 'object' ? instanceId?.instanceId || instanceId?.id : instanceId;
  return request.post({ url: `/bpm/process-instance/approval-instance/${id}` });
}
