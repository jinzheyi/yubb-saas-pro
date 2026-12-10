import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 流程定义(实例)
const api = {
  listCategory: '/bpm/process/list-category?keyword=', // 获取所有分类流程定义列表
  updateStateId: '/bpm/process/update-state', // 根据流程定义ID更新流程状态
  updateProcessSort: '/bpm/process/sort', // 流程组排序
  delete: '/bpm/process/delete', // 根据流程定义ID删除流程定义相关信息
  create: '/bpm/process/create', // 创建添加
  get: '/bpm/process/get', // 查询Id信息
  clone: '/bpm/process/clone', // 查询 id 克隆流程定义信息
};

function flowDefinitionListCategoryApi(data: any) {
  const keyword = data.keyword;
  return defHttp.request({
    url: api.listCategory + (keyword ? keyword : ''),
    method: 'post',
    data,
  });
}

function flowDefinitionUpdateStateIdApi(data: any) {
  return defHttp.request({
    url: `${api.updateStateId}-${data.id}?state=${data.state}`,
    method: 'post',
  });
}

function updateProcessSortApi(data: any) {
  return defHttp.request({
    url: api.updateProcessSort,
    method: 'post',
    data,
  });
}

function flowDefinitionUpdateSortIdApi(data: any) {
  return defHttp.request({
    url: `${api.updateStateId}-${data.id}`,
    method: 'post',
  });
}
function flowDefinitionDeleteApi(data: any) {
  const id = typeof data === 'object' ? data.id : data;
  return defHttp.request({
    url: `${api.delete}?id=${id}`,
    method: 'post',
  });
}

function flowDefinitionCreateApi(data: any) {
  return defHttp.request({
    url: api.create,
    method: 'post',
    data,
  });
}

function flowDefinitionGetApi(data: any) {
  const id = typeof data === 'object' ? data.id : data;
  return defHttp.request({
    url: `${api.get}?id=${id}`,
    method: 'get',
  });
}

function flowDefinitionCloneApi(data: any) {
  const id = typeof data === 'object' ? data.id : data;
  return defHttp.request({
    url: `${api.clone}?id=${id}`,
    method: 'get',
  });
}

export default {
  flowDefinitionListCategoryApi,
  flowDefinitionUpdateStateIdApi,
  updateProcessSortApi,
  flowDefinitionUpdateSortIdApi,
  flowDefinitionDeleteApi,
  flowDefinitionCreateApi,
  flowDefinitionGetApi,
  flowDefinitionCloneApi,
};
