import { defHttp } from '@/config/axios/defHttpCompat';

const api = {
  list: '/bpm/work-calendar/list',
  save: '/bpm/work-calendar/save',
  saveBatch: '/bpm/work-calendar/save-batch',
  delete: '/bpm/work-calendar/delete',
};

export function listWorkCalendarApi(year: number) {
  return defHttp.get({ url: api.list, params: { year } });
}

export function saveWorkCalendarApi(data: any) {
  return defHttp.post({ url: api.save, data });
}

export function saveWorkCalendarBatchApi(data: any) {
  return defHttp.post({ url: api.saveBatch, data });
}

export function deleteWorkCalendarApi(id: number | string) {
  return defHttp.delete({ url: `${api.delete}/${id}` });
}
