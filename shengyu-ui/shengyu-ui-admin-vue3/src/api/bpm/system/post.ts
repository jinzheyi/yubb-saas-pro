import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 岗位管理
const api = {
  page: '/sys/post/page',
  create: '/sys/post/create',
  update: '/sys/post/update',
  delete: '/sys/post/delete',
  status: 'sys/post/status',
};
/**
 * 岗位管理 - 列表
 */
function postPageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'post',
    data,
  });
}

/**
 * 岗位管理 - 新增编辑保存
 */
function postAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

/**
 * 岗位管理 - 删除
 */
function postDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function postStatusApi(data: any) {
  return defHttp.request({
    url: api.status + `/${data.id}?status=${data.status}`,
    method: 'post',
  });
}

export default {
  postPageApi,
  postAddOrEditSaveApi,
  postDeleteApi,
  postStatusApi,
};
