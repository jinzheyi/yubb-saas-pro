import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 扩展配置
const api = {
  page: '/sys/configure/page',
  create: '/sys/configure/create',
  update: '/sys/configure/update',
  delete: '/sys/configure/delete',
  status: 'sys/configure/status',
};
/**
 * 扩展配置 - 列表
 */
function configurePageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'post',
    data,
  });
}

/**
 * 扩展配置 - 新增编辑保存
 */
function configureAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

/**
 * 扩展配置 - 删除
 */
function configureDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function configureStatusApi(data: any) {
  return defHttp.request({
    url: api.status + `/${data.id}?status=${data.status}`,
    method: 'post',
  });
}

export default {
  configurePageApi,
  configureAddOrEditSaveApi,
  configureDeleteApi,
  configureStatusApi,
};
