import request from '@/config/axios';

function dictPageApi(params: any) {
  return request.get({ url: '/system/dict-type/page', params });
}

async function getSimpleDictDataList(): Promise<any[]> {
  const list: any = await request.get({ url: '/system/dict-data/simple-list' });
  return Array.isArray(list) ? list : [];
}

async function dictListParentApi() {
  const list = await getSimpleDictDataList();
  const seen = new Set<string>();
  const parents: any[] = [];
  for (const item of list) {
    const type = item.dictType || item.type;
    if (type && !seen.has(type)) {
      seen.add(type);
      parents.push({
        name: type,
        code: type,
        type,
      });
    }
  }
  return parents;
}

// 通过字典编码查询表单下拉选择项列表
async function dictListSelectOptionApi(code: string) {
  const list = await getSimpleDictDataList();
  return list
    .filter((item: any) => (item.dictType || item.type) === code)
    .map((item: any) => ({
      ...item,
      value: item.value,
      label: item.label,
    }));
}

function dictAddOrEditSaveApi(data: any) {
  return data.id
    ? request.put({ url: '/system/dict-type/update', data })
    : request.post({ url: '/system/dict-type/create', data });
}

function dictDeleteApi(id: any) {
  return request.delete({ url: `/system/dict-type/delete?id=${id}` });
}

function dictStatusApi(data: any) {
  return request.put({ url: '/system/dict-type/update', data });
}

export default {
  dictPageApi,
  dictListParentApi,
  dictListSelectOptionApi,
  dictAddOrEditSaveApi,
  dictDeleteApi,
  dictStatusApi,
};
