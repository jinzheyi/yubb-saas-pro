/*
 * @Description: 流程监控
 * @Author: 
 * @Date: 2026-01-13 09:42:32
 */
import { defHttp } from '@/config/axios/defHttpCompat';

enum Api {
  list = '/bpm/process-instance-monitor/page',
  metrics = '/bpm/process-instance-monitor/metrics',
  auditLog = '/bpm/process-instance-monitor/audit-log',
  variable = '/bpm/process-instance-monitor/variable',
  terminate = '/bpm/process-instance-monitor/terminate',
  resume = '/bpm/process-instance-monitor/resume',
  destroy = '/bpm/process-instance-monitor/destroy',
  remove = '/bpm/process-instance-monitor/remove',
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

export const getMonitorMetrics = () =>
  defHttp.post({ url: Api.metrics });

export const getMonitorAuditLogs = (instanceId) =>
  defHttp.get({ url: `${Api.auditLog}/${instanceId}` });

export const getInstanceVariables = (instanceId) =>
  defHttp.post({ url: `${Api.variable}/${instanceId}` });

export const terminateInstance = (instanceId, reason?: string) =>
  defHttp.post({ url: `${Api.terminate}/${instanceId}`, params: reason ? { reason } : {} });

export const resumeInstance = (instanceId, reason?: string) =>
  defHttp.post({ url: `${Api.resume}/${instanceId}`, params: reason ? { reason } : {} });

export const destroyInstance = (data: { instanceId: any; opinion?: string }) =>
  defHttp.post({ url: Api.destroy, data });

export const removeInstances = (data: any[]) =>
  defHttp.post({ url: Api.remove, data });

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
