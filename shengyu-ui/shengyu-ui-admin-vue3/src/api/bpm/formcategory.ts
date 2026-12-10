import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 流程表单分类
const api = {
  update: '/bpm/form-category/update', // id修改信息
  page: '/bpm/form-category/page', // 分页列表
  listTree: '/bpm/form-category/list-tree', // 树列表
  delete: '/bpm/form-category/delete', // 根据ids删除
  create: '/bpm/form-category/create', // 创建
  listAll: '/bpm/form-category/list-all', // 列表 (所有部门)
  getOneDetail: '/bpm/form-category/get', // 查询id信息
};

function formCategoryPageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'post',
    data,
  });
}

function formCategoryAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

function formCategoryListTreeApi(data: any) {
  return defHttp.request({
    url: api.listTree,
    method: 'post',
    data,
  });
}

function formCategoryDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function formCategoryDetailApi(id: any) {
  return defHttp.request({
    url: `${api.getOneDetail}?id=${id}`,
    method: 'get',
  });
}

function formCategoryListAllApi() {
  return defHttp.request({
    url: api.listAll,
    method: 'get',
  });
}

export default {
  formCategoryPageApi,
  formCategoryAddOrEditSaveApi,
  formCategoryDeleteApi,
  formCategoryDetailApi,
  formCategoryListAllApi,
  formCategoryListTreeApi,
};
