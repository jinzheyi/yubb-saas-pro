import request from '@/config/axios';

const role = {
  rolePageApi: async (data?: any) => {
    if ((window as any).__BPM_MOBILE_AUTH__) {
      const list: any = await request.get({ url: '/bpm/role/simple-list' });
      const all = Array.isArray(list) ? list : [];
      const page = Number(data?.page || 1);
      const pageSize = Math.min(Number(data?.pageSize || 100), 100);
      const start = (page - 1) * pageSize;
      return {
        records: all.slice(start, start + pageSize),
        total: all.length,
      };
    }
    const res: any = await request.get({
      url: '/system/role/page',
      params: {
        pageNo: data?.page || 1,
        pageSize: Math.min(Number(data?.pageSize || 100), 100),
      },
    });
    return {
      records: res?.list || [],
      total: res?.total || 0,
    };
  },
  roleListTreeApi: () =>
    request.get({ url: (window as any).__BPM_MOBILE_AUTH__ ? '/bpm/role/simple-list' : '/system/role/simple-list' }),
  roleListAllApi: () =>
    request.get({ url: (window as any).__BPM_MOBILE_AUTH__ ? '/bpm/role/simple-list' : '/system/role/simple-list' }),
  roleSaveApi: (data: any) =>
    data.id
      ? request.put({ url: '/system/role/update', data })
      : request.post({ url: '/system/role/create', data }),
  roleDeleteApi: (id: any) => request.delete({ url: `/system/role/delete?id=${id}` }),
  roleStatusApi: (data: any) =>
    request.put({ url: '/system/role/update-status', data: { id: data.id, status: data.status } }),
};
export default role;
