/*
 * @Description: 流程监控
 * @Author: 
 * @Date: 2026-01-13 09:42:32
 */
import { defHttp } from '@/config/axios/defHttpCompat';

enum Api {
  list = '/bpm/process-instance-monitor/page',
  updateProcessForm = '/bpm/process-instance-monitor/updateProcessForm',
  updateProcessModel = '/bpm/process-instance-monitor/updateProcessModel',
  jumpApprove = '/bpm/process-instance-monitor/jump',
  getApprovedNodes = '/bpm/process-instance-monitor/approved-nodes'
}

/**
 * 列表接口
 * @param params
 */
export const list = (data) =>
  defHttp.post({ url: Api.list, data });

/**
 * 修改表单信息
 * @param params
 */
export const updateProcessForm = (data) =>
  defHttp.post({ url: Api.updateProcessForm, data });

/**
 * 修改表单模型
 * @param params
 */
export const updateProcessModel = (data) =>
  defHttp.post({ url: Api.updateProcessModel, data });

/**
 * 任务跳转
 * @param params
 */
export const jumpApprove = (data) =>
  defHttp.post({ url: Api.jumpApprove, data });

/**
 * 获取可跳转的已审批节点
 * @param instanceId 流程实例编号
 */
export const getApprovedNodes = (instanceId: string) =>
  defHttp.post({url: `${Api.getApprovedNodes}/${instanceId}`});
