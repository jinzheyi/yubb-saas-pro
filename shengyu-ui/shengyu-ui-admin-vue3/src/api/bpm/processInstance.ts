import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';
// 获取所有分类流程定义列表
export function processInstanceGetApi(processId: any) {
  return defHttp.request({
    url: `/bpm/process/get?id=${processId}`,
    method: 'get',
  });
}

// 删除流程实例
export function processInstanceRemoveApi(instanceId: any) {
  return defHttp.request({
    url: `/bpm/process-instance/remove`,
    method: 'post',
    data: Array.isArray(instanceId) ? instanceId : [instanceId],
  });
}
