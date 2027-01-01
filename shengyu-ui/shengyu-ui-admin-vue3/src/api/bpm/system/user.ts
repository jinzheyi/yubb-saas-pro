import request from '@/config/axios';

/**
 * 用户管理 - 分页列表
 */
async function userPageApi(data?: any) {
  if ((window as any).__BPM_MOBILE_AUTH__) {
    const keyword = (data?.data?.realName || data?.data?.username || '').trim();
    const res: any = await request.get({
      url: '/system/user/list',
      params: {
        deptId: data?.data?.departmentId || undefined,
      },
    });
    const all = (Array.isArray(res) ? res : res?.list || []).map((item: any) => ({
      ...item,
      realName: item.nickname || item.username,
      name: item.nickname || item.username,
    }));
    const filtered = keyword
      ? all.filter((u: any) => String(u.realName || '').includes(keyword) || String(u.username || '').includes(keyword))
      : all;
    const page = Number(data?.page || 1);
    const pageSize = Math.min(Number(data?.pageSize || 10), 100);
    const start = (page - 1) * pageSize;
    return {
      records: filtered.slice(start, start + pageSize),
      total: filtered.length,
    };
  }
  const res: any = await request.get({
    url: '/system/user/page',
    params: {
      pageNo: data?.page || 1,
      pageSize: Math.min(Number(data?.pageSize || 10), 100),
      nickname: data?.data?.realName || data?.data?.username || undefined,
      deptId: data?.data?.departmentId || undefined,
    },
  });
  const records = (res?.list || []).map((item: any) => ({
    ...item,
    realName: item.nickname || item.username,
    name: item.nickname || item.username,
  }));
  return {
    records,
    total: res?.total || 0,
  };
}

/**
 * 用户管理 - 新增编辑保存
 */
function userAddOrEditSaveApi(data: any) {
  return data.id
    ? request.put({ url: '/system/user/update', data })
    : request.post({ url: '/system/user/create', data });
}

/**
 * 用户管理 - 删除
 */
function userDeleteApi(id: any) {
  return request.delete({ url: `/system/user/delete?id=${id}` });
}

/**
 * 用户管理 - 重置密码
 */
function userResetPasswordApi(data: any) {
  return request.put({ url: '/system/user/update-password', data });
}

function userAssignRolesApi(data: any) {
  return request.post({ url: '/system/permission/assign-user-role', data });
}

function userAssignDepartmentApi(data: any) {
  return request.put({ url: '/system/user/update', data });
}

function userRoleIdsApi(data: any) {
  return request.get({ url: `/system/permission/list-user-roles?userId=${data.id}` });
}

/**
 * 用户信息
 */
export function userGetApi(id: string) {
  return request.get({ url: `/system/user/get?id=${id}` });
}

export function userStatusApi(data: any) {
  return request.put({ url: '/system/user/update-status', data: { id: data.id, status: data.status } });
}

const user = {
  userPageApi,
  userAddOrEditSaveApi,
  userDeleteApi,
  userResetPasswordApi,
  userAssignRolesApi,
  userRoleIdsApi,
  userGetApi,
  userAssignDepartmentApi,
  userStatusApi,
};
export default user;
