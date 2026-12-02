import request from '@/config/axios'

export interface ImMemeVO {
  id?: number
  title: string
  url: string
  thumbUrl?: string
  width?: number
  height?: number
  mimeType?: string
  tags?: string
  sortNo?: number
  usageCount?: number
  status: number
  createTime?: Date
}

export interface ImMemeInitImportRespVO {
  totalCount: number
  importedCount: number
  skippedCount: number
  failedCount: number
}

export const getImMemePage = (params: PageParam & { keyword?: string; status?: number }) => {
  return request.get({ url: '/system/im-meme/page', params })
}

export const getImMeme = (id: number) => {
  return request.get({ url: '/system/im-meme/get?id=' + id })
}

export const createImMeme = (data: ImMemeVO) => {
  return request.post({ url: '/system/im-meme/create', data })
}

export const updateImMeme = (data: ImMemeVO) => {
  return request.put({ url: '/system/im-meme/update', data })
}

export const updateImMemeStatus = (id: number, status: number) => {
  return request.put({ url: `/system/im-meme/update-status?id=${id}&status=${status}` })
}

export const deleteImMeme = (id: number) => {
  return request.delete({ url: '/system/im-meme/delete?id=' + id })
}

export const uploadImMemeImage = (file: File) => {
  return request.upload({ url: '/system/im-meme/upload-image', data: { file } })
}

export const initImportImMeme = () => {
  return request.post<ImMemeInitImportRespVO>({
    url: '/system/im-meme/init-import',
    timeout: 120000
  })
}
