import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

const api = {
  batchGetUrl: '/v1/service-file/batchGetUrl',
  deleteUrl: '/v1/service-file/removeBind',
};
// 批量获取文件访问地址
function batchGetUrlApi(data: any): AxiosPromise {
  return defHttp.request({
    url: api.batchGetUrl,
    method: 'get',
    data,
  });
}

// 删除文件
function deleteUrlApi(data: any): AxiosPromise {
  return defHttp.request({
    url: api.deleteUrl,
    method: 'put',
    data,
  });
}

export default {
  batchGetUrlApi,
  deleteUrlApi,
};
