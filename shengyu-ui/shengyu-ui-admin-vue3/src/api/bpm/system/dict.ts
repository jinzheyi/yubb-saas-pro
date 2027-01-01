import request from '@/config/axios';

const dictOptionsCache = new Map<string, Promise<any[]>>();

export function clearDictOptionsCache() {
  dictOptionsCache.clear();
}

function dictPageApi(params: any) {
  return request.get({ url: '/system/dict-type/page', params });
}

async function getSimpleDictDataList(): Promise<any[]> {
  const list: any = await request.get({ url: '/system/dict-data/simple-list' });
  return Array.isArray(list) ? list : [];
}

/**
 * 获取全部字典类型（含中文名称与编码）
 */
async function dictListParentApi() {
  const res: any = await request.get({ url: '/system/dict-data/type-simple-list' });
  const list = Array.isArray(res) ? res : [];
  const seen = new Set<string>();
  const parents: any[] = [];
  for (const item of list) {
    const type = item.type || item.dictType;
    const name = item.name || type;
    if (type && !seen.has(type)) {
      seen.add(type);
      const label = name && name !== type ? `${name}（${type}）` : type;
      parents.push({
        id: item.id,
        name,
        code: type,
        type,
        label,
        value: type,
      });
    }
  }
  return parents;
}

/**
 * 通过字典编码查询表单下拉选择项列表（带内存缓存，避免重复请求全量字典）
 */
async function dictListSelectOptionApi(code: string) {
  if (!code) return [];
  if (!dictOptionsCache.has(code)) {
    const promise = request
      .get({ url: '/system/dict-data/type', params: { type: code } })
      .then((list: any) => {
        if (Array.isArray(list)) {
          return list.map((item: any) => ({
            ...item,
            value: item.value,
            label: item.label,
          }));
        }
        return [];
      })
      .catch(async () => {
        dictOptionsCache.delete(code);
        if ((window as any).__BPM_MOBILE_AUTH__) {
          return [];
        }
        const list = await getSimpleDictDataList();
        return list
          .filter((item: any) => (item.dictType || item.type) === code)
          .map((item: any) => ({
            ...item,
            value: item.value,
            label: item.label,
          }));
      });
    dictOptionsCache.set(code, promise);
  }
  return dictOptionsCache.get(code)!;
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
