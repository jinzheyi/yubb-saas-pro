import request from '@/config/axios'

export interface AiModelConfigVO {
  id?: number
  name: string
  provider?: string
  baseUrl: string
  apiKey?: string
  apiKeyConfigured?: boolean
  model: string
  temperature?: number
  maxTokens?: number
  timeoutSeconds?: number
  enabled?: boolean
  systemPrompt?: string
  remark?: string
  createTime?: string
}

export const listAiModelConfig = () => {
  return request.get({ url: '/system/ai-model-config/list' })
}

export const saveAiModelConfig = (data: AiModelConfigVO) => {
  return request.post({ url: '/system/ai-model-config/save', data })
}

export const deleteAiModelConfig = (id: number) => {
  return request.delete({ url: `/system/ai-model-config/delete/${id}` })
}

export const testAiModelConfig = (id: number) => {
  return request.post({ url: `/system/ai-model-config/test/${id}` })
}

export const setAiModelConfigMaster = (id: number) => {
  return request.post({ url: `/system/ai-model-config/set-master/${id}` })
}
