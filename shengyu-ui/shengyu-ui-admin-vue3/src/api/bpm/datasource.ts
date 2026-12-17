import { defHttp } from '@/config/axios/defHttpCompat';

export interface BpmDataSourceVO {
  id?: number;
  dsCode: string;
  dsName: string;
  dsType: 'SPRING_BEAN' | 'HTTP_API' | 'SQL_QUERY' | 'DICT';
  configJson: string;
  paramSchema?: string;
  resultSchema?: string;
  status?: number;
  remark?: string;
}

export const bpmDataSourceApi = {
  page: (params: any) => defHttp.get({ url: '/bpm/datasource/page', params }),
  simpleList: () => defHttp.get({ url: '/bpm/datasource/simple-list' }),
  create: (data: BpmDataSourceVO) => defHttp.post({ url: '/bpm/datasource/create', data }),
  update: (data: BpmDataSourceVO) => defHttp.post({ url: '/bpm/datasource/update', data }),
  delete: (id: number) => defHttp.delete({ url: '/bpm/datasource/delete', params: { id } }),
  execute: (dsCode: string, params: Record<string, any> = {}) =>
    defHttp.post({ url: '/bpm/datasource/execute', data: { dsCode, params } }),
  test: (dsType: string, configJson: string, params: Record<string, any> = {}) =>
    defHttp.post({ url: '/bpm/datasource/test', data: { dsType, configJson, params } }),
};

export default bpmDataSourceApi;
