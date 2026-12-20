import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl 流程表单分类
const api = {
  update: '/bpm/form-template/update', // id修改信息
  page: '/bpm/form-template/page', // 分页列表
  delete: '/bpm/form-template/delete', // 根据ids删除
  create: '/bpm/form-template/create', // 创建
  getOneDetail: '/bpm/form-template/get', // 查询id信息
  getSimpleList: '/bpm/form-template/page-simple', // 分页列表 简单
  usage: '/bpm/form-template/usage', // 模板引用情况
  status: '/bpm/form-template/status', // 更新模板状态
};

function formTemplatePageApi(data: any) {
  return defHttp.request({
    url: api.page,
    method: 'post',
    data,
  });
}

function formTemplateSimpleListApi(data: any) {
  return defHttp.request({
    url: api.getSimpleList,
    method: 'post',
    data,
  });
}

function formTemplateAddOrEditSaveApi(data: any) {
  return defHttp.request({
    url: data.id ? api.update : api.create,
    method: 'post',
    data,
  });
}

function formTemplateDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete,
    method: 'post',
    data,
  });
}

function formTemplateDetailApi(id: any) {
  return defHttp.request({
    url: `${api.getOneDetail}?id=${id}`,
    method: 'get',
  });
}

function formTemplateUsageApi(id: any) {
  return defHttp.request({
    url: `${api.usage}?id=${id}`,
    method: 'get',
  });
}

function formTemplateStatusApi(id: any, status: any) {
  return defHttp.request({
    url: `${api.status}/${id}`,
    method: 'post',
    params: { status },
  });
}

export default {
  formTemplatePageApi,
  formTemplateAddOrEditSaveApi,
  formTemplateDeleteApi,
  formTemplateDetailApi,
  formTemplateSimpleListApi,
  formTemplateUsageApi,
  formTemplateStatusApi,
};
