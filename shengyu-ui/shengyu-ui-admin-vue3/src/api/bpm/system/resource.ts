import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 菜单、接口管理
const api = {
  page: '/sys/resource/page',
  listTree: '/sys/resource/list-tree',
  listApi: '/sys/resource/list-api',
  create: '/sys/resource/create',
  update: '/sys/resource/update',
  delete: '/sys/resource/delete',
  sysSourceUpdate: '/sys/resource-api/update', // 根据 id 修改信息
  sysSourceDelete: '/sys/resource-api/delete', // 根据 ids 删除
  sysSourceCreate: '/sys/resource-api/create', // 创建
  sysSourceGet: '/sys/resource-api/get', // 查询id信息
};

/**
 * 菜单管理 - 列表
 */
function resourcePageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'get',
    data,
  });
}

function resourceListTreeApi(data: any) {
  return defHttp.request({
    url: api.listTree,
    method: 'get',
    data,
  });
}

function resourceListApi(params: any) {
  return defHttp.request({
    url: api.listApi,
    method: 'get',
    params,
  });
}

/**
 * 菜单管理 - 新增编辑保存
 */
function resourceAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

/**
 * 菜单管理 - 删除
 */
function resourceDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function sysSourceUpdateApi(data: any) {
  /**
	 * {
  "id": 0,
  "resourceId": 0,
  "code": "string",
  "remark": "string"
}
	 */
  return defHttp.request({
    url: api.sysSourceUpdate,
    method: 'post',
    data,
  });
}

function sysSourceDeleteApi(data: any) {
  return defHttp.request({
    url: api.sysSourceDelete,
    method: 'post',
    data,
  });
}

function sysSourceCreateApi(data: any) {
  return defHttp.request({
    url: api.sysSourceCreate,
    method: 'post',
    data,
  });
}

function sysSourceGetApi(params: any) {
  return defHttp.request({
    url: api.sysSourceGet,
    method: 'get',
    params,
  });
}

export default {
  resourcePageApi,
  resourceListTreeApi,
  resourceListApi,
  resourceAddOrEditSaveApi,
  resourceDeleteApi,
  sysSourceUpdateApi,
  sysSourceDeleteApi,
  sysSourceCreateApi,
  sysSourceGetApi,
};
