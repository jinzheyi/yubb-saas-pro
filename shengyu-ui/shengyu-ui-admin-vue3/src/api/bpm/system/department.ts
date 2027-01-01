/*
 * @Description: 
 * @Author: 
 * @Date: 2025-10-31 11:29:10
 */
import request from '@/config/axios';
import { listToTree } from '@/utils/tree';

/**
 * 部门管理 - 树形列表
 */
async function departmentPageApi(_data?: any) {
  const url = (window as any).__BPM_MOBILE_AUTH__ ? '/system/dept/org-tree' : '/system/dept/simple-list';
  const list: any = await request.get({ url });
  const normalized = (Array.isArray(list) ? list : []).map((item: any) => ({
    ...item,
    title: item.name,
    key: item.id,
    value: item.id,
  }));
  return listToTree(normalized, { id: 'id', pid: 'parentId', children: 'children' });
}

/**
 * 异步获取部门树列表
 */
const queryDepartTreeSync = async (_params?: any) => {
  return await departmentPageApi(_params);
};

function departmentAddOrEditSaveApi(data: any) {
  return data.id
    ? request.put({ url: '/system/dept/update', data })
    : request.post({ url: '/system/dept/create', data });
}

function departmentDeleteApi(id: any) {
  return request.delete({ url: `/system/dept/delete?id=${id}` });
}

function departmentListAllApi() {
  const url = (window as any).__BPM_MOBILE_AUTH__ ? '/system/dept/org-tree' : '/system/dept/simple-list';
  return request.get({ url });
}

function departmentStatusApi(data: any) {
  return request.put({ url: '/system/dept/update', data });
}

export default {
  departmentPageApi,
  departmentAddOrEditSaveApi,
  departmentDeleteApi,
  departmentListAllApi,
  departmentStatusApi,
  queryDepartTreeSync,
};
