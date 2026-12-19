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
  /**
   * 运行态执行数据源。
   * @param processInstanceId 当前流程实例 ID（可选）：审批单填写/查看时传入，
   *   后端据此解析 ${sys.startUserId}（流程发起人）等流程上下文变量；发起单不传（后端按发起人=当前登录用户处理）
   */
  execute: (dsCode: string, params: Record<string, any> = {}, processInstanceId?: string | number) =>
    defHttp.post({
      url: '/bpm/datasource/execute',
      data: processInstanceId == null || `${processInstanceId}` === '' ? { dsCode, params } : { dsCode, params, processInstanceId },
    }),
  test: (dsType: string, configJson: string, params: Record<string, any> = {}) =>
    defHttp.post({ url: '/bpm/datasource/test', data: { dsType, configJson, params } }),
};

export default bpmDataSourceApi;
