import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl
const api = {
  create: '/bpm/process/create', // 新增创建流程
  delete: '/bpm/process/delete', // 删除流程
  listCategory: '/bpm/process/list-category', // 流程分类定义列表列表
  clone: '/bpm/process/clone', // 复制流程
  updateProcessState: '/bpm/process/update-state', // 更新流程状态
  detailProcess: '/bpm/process/get', // 流程详情
  launchDetailProcess: '/bpm/process/launch-detail', // 发起审批流程详情（普通员工可读）
  launchProcessList: '/bpm/process/list-launch', // 发起审批流程列表
  releaseProcess: '/bpm/process/release', // 发布流程
  processListNodeMap: '/bpm/process/list-node-map', // 根据 id 获取节点 map 列表
  processNodeModel: '/bpm/process/node-model', // 根据 id 获取模型
  processLaunch: '/bpm/process/launch', // 发起流程
  childProcessTop10: '/bpm/process/list-child-top10', // 查询满足条件的前10条子流程列表
  pageHistoryList: '/bpm/process/page-history', // 历史分页列表
  checkoutHistory: '/bpm/process/checkout', // 根据Id签出历史流程
  businessProcess: '/bpm/process/business', // 根据Key查询业务流程信息
  carbonCopyProcess: '/bpm/process-task/carbon-copy', // 手动抄送任务
  monitorCarbonCopy: '/bpm/process-instance-monitor/carbon-copy', // 流程监控抄送
  checkKey: '/bpm/process/check-key', // 校验流程标识是否已被占用
};

function progressCreateApi(data: any) {
  return defHttp.request({
    url: api.create,
    method: 'post',
    data,
  });
}

function progressDeleteApi(data: any) {
  return defHttp.request({
    url: api.delete + '?id=' + data.id,
    method: 'post',
  });
}
function progressListCategoryApi(data: any) {
  return defHttp.request({
    url: api.listCategory,
    method: 'post',
    data,
  });
}

function launchProcessListApi(data?: any) {
  return defHttp.request({
    url: api.launchProcessList,
    method: 'post',
    data: data || {},
  });
}

function releaseProcessApi(data: any) {
  return defHttp.request({
    url: `${api.releaseProcess}?id=${data.id}`,
    method: 'post',
  });
}

function processListNodeMapApi(id: string) {
  return defHttp.request({
    url: `${api.processListNodeMap}?id=${id}`,
    method: 'post',
  });
}
// 有问题 不再使用
function processNodeModelApi(id: string) {
  return defHttp.request({
    url: `${api.processNodeModel}?id=${id}`,
    method: 'post',
  });
}

function processLaunchApi(data) {
  return defHttp.request({
    url: api.processLaunch,
    method: 'post',
    data,
  });
}

function progressCloneApi(data: any) {
  return defHttp.request({
    url: api.clone + '?id=' + data.id,
    method: 'get',
  });
}
function processUpdateStateApi(data: any) {
  return defHttp.request({
    url: `${api.updateProcessState}-${data.id}` + '?state=' + data.state,
    method: 'post',
  });
}

function childProcessTop10Api(data: any) {
  return defHttp.request({
    url: api.childProcessTop10,
    method: 'post',
    params: { keyword: data?.keyword || '' },
  });
}

function processDetailApi(id: any) {
  return defHttp.request({
    url: `${api.detailProcess}?id=${id}`,
    method: 'get',
  });
}

function processLaunchDetailApi(id: any) {
  return defHttp.request({
    url: `${api.launchDetailProcess}?id=${id}`,
    method: 'get',
  });
}

// pageHistoryList: '/bpm/process/page-history', // 历史分页列表
// checkoutHistory: '/bpm/process/checkout' // 根据Id签出历史流程
//{
//   "page": 0,
//   "pageSize": 0,
//   "data": {
//     "processId": 0,
//     "processName": "string"
//   }
// }
function pageHistoryListApi(data: any) {
  return defHttp.request({
    url: api.pageHistoryList,
    method: 'post',
    data,
  });
}

function checkoutHistoryApi(id: any) {
  return defHttp.request({
    url: `${api.checkoutHistory}?id=${id}`,
    method: 'post',
  });
}

export function progressBusinessApi() {
  return defHttp.request({
    url: api.businessProcess + '?key=purchaseOrder',
    method: 'get',
  });
}

function carbonCopyProcessApi(data: any) {
  return defHttp.request({
    url: api.carbonCopyProcess,
    method: 'post',
    data,
  });
}

//流程监控抄送
function monitorCarbonCopy(data: any) {
  return defHttp.request({
    url: api.monitorCarbonCopy,
    method: 'post',
    data,
  });
}

/**
 * 获取消息扩展参数
 * @param data 
 * @returns 
 */
function getTemplateParam(_data?: any) {
  return Promise.resolve({ data: [] });
}

export default {
  progressCreateApi,
  progressDeleteApi,
  progressListCategoryApi,
  processListNodeMapApi,
  processNodeModelApi,
  processLaunchApi,
  progressCloneApi,
  processUpdateStateApi,
  processDetailApi,
  processLaunchDetailApi,
  launchProcessListApi,
  releaseProcessApi,
  childProcessTop10Api,
  pageHistoryListApi,
  checkoutHistoryApi,
  progressBusinessApi,
  carbonCopyProcessApi,
  getTemplateParam,
  monitorCarbonCopy,
  getTriggerActionsApi,
  getTriggerLogsApi,
  retryTriggerLogApi
};

/** 校验流程标识是否已被占用：返回 true 表示已存在 */
export function processCheckKeyApi(processKey: string, id?: number | string) {
  return defHttp.get({ url: api.checkKey, params: { processKey, id } });
}

export function getTriggerActionsApi() {
  return defHttp.get({ url: '/bpm/trigger/actions' });
}

export function getTriggerLogsApi(instanceId: string | number) {
  return defHttp.get({ url: '/bpm/trigger/log/list', params: { instanceId } });
}

export function retryTriggerLogApi(id: string | number) {
  return defHttp.post({ url: `/bpm/trigger/log/${id}/retry` });
}
