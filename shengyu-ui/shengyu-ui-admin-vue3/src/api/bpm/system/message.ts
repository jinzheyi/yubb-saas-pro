import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

/**
 * 获取路由列表
 */
function getMessage() {
  return defHttp.request({
    url: '/sys/message/inform',
    method: 'get',
    // extraConfig: { showFullscreenLoading: true }
  });
}

function getMessageInfo(data: any) {
  return defHttp.request({
    url: '/sys/message/page',
    method: 'post',
    data,
  });
}

function getMessageMyInfoApi(data: any) {
  return defHttp.request({
    url: '/sys/message/page-my',
    method: 'post',
    data,
  });
}

function getMessageInfoById(id: any) {
  return defHttp.request({
    url: '/sys/message/get?id=' + id,
    method: 'get',
  });
}

function readMessageApi(data: any) {
  return defHttp.request({
    url: '/sys/message/read',
    method: 'post',
    data,
  });
}

/**
 * 扩展配置 - 删除
 */
function messageDeleteApi(data: any) {
  return defHttp.request({
    url: '/sys/message/delete',
    method: 'post',
    data,
  });
}
export default {
  getMessage,
  getMessageInfo,
  getMessageInfoById,
  messageDeleteApi,
  getMessageMyInfoApi,
  readMessageApi,
};
