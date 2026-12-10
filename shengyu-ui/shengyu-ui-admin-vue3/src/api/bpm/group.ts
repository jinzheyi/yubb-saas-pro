import { defHttp } from '@/config/axios/defHttpCompat';

// apiUrl 流程分组
const api = {
  listAll: '/bpm/process-category/list-all',
  create: '/bpm/process-category/create',
  update: '/bpm/process-category/update',
  delete: '/bpm/process-category/delete',
  sort: '/bpm/process-category/sort',
};
/**
 * 流程分组 - 列表
 */
function flowGroupListAllApi(data: any) {
  return defHttp.request({
    url: api.listAll,
    method: 'post',
    data,
  });
}

/**
 * 流程分组 - 新增编辑保存
 */
function flowGroupAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

/**
 * 流程分组 - 删除
 */
function flowGroupDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function flowGroupSortApi(data: any) {
  return defHttp.request({
    url: api.sort,
    method: 'post',
    data,
  });
}

export default {
  flowGroupListAllApi,
  flowGroupAddOrEditSaveApi,
  flowGroupDeleteApi,
  flowGroupSortApi,
};
