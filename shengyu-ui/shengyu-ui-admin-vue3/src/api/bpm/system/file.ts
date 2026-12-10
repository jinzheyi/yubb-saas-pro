import { defHttp } from '@/config/axios/defHttpCompat';

/**
 * 上传文件
 *
 * @param file
 */
export function uploadFile(file: File) {
  const formData = new FormData();
  formData.append('file', file);
  return defHttp.request({
    url: '/mail/upload',
    method: 'post',
    data: formData,
    headers: {
      'Content-Type': 'multipart/form-data',
    },
  });
}

/**
 * 删除文件
 *
 * @param path
 */
export function deleteFile(path?: string) {
  return defHttp.request({
    url: '/todo_addyouUrl',
    method: 'delete',
    params: { path: path },
  });
}
