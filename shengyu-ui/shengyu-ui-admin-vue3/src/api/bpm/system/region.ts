import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 行政区域
const api = {
  page: '/sys/region/list-tree',
  create: '/sys/region/create',
  update: '/sys/region/update',
  delete: '/sys/region/delete',
};
/**
 * 行政区域 - 列表
 */
function regionPageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'post',
    data,
  });
}

/**
 * 行政区域 - 新增编辑保存
 */
function regionAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

/**
 * 行政区域 - 删除
 */
function regionDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}
export default {
  regionPageApi,
  regionAddOrEditSaveApi,
  regionDeleteApi,
};
