import { defHttp } from '@/config/axios/defHttpCompat'

export interface PrintTemplateVO {
  id?: number
  formTemplateId?: number | null
  name: string
  content: string
  paper?: string
  isDefault?: boolean
  status?: number
  remark?: string
}

const api = {
  page: '/bpm/print-template/page',
  listByForm: '/bpm/print-template/list-by-form',
  get: '/bpm/print-template/get',
  save: '/bpm/print-template/save',
  delete: '/bpm/print-template/delete'
}

export function pagePrintTemplateApi(params: any) {
  return defHttp.post({ url: api.page, params })
}

export function listPrintTemplateByFormApi(formTemplateId?: number | string) {
  return defHttp.get({
    url: api.listByForm,
    params: formTemplateId != null && formTemplateId !== '' ? { formTemplateId } : undefined
  })
}

export function getPrintTemplateApi(id: number | string) {
  return defHttp.get({ url: api.get, params: { id } })
}

export function savePrintTemplateApi(data: PrintTemplateVO) {
  return defHttp.post({ url: api.save, data })
}

export function deletePrintTemplateApi(id: number | string) {
  return defHttp.post({ url: api.delete, params: { id } })
}
