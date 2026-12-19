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
  updateProcessInfo = '/bpm/process-instance-monitor/updateProcessInfo',
  jumpApprove = '/bpm/process-instance-monitor/jump',
  getApprovedNodes = '/bpm/process-instance-monitor/approved-nodes',
  trend = '/bpm/process-instance-monitor/trend',
  nodeDuration = '/bpm/process-instance-monitor/node-duration',
  trace = '/bpm/process-instance-monitor/trace',
  forceArchive = '/bpm/process-instance-monitor/force-archive'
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

/** 强制归档：自动完成全部在途任务并正常归档流程实例（运维兜底） */
export const forceArchiveInstance = (instanceId, reason?: string) =>
  defHttp.post({ url: `${Api.forceArchive}/${instanceId}`, params: reason ? { reason } : {} });

/** 督办：向当前待办人发送催办提醒 */
export const urgeInstance = (instanceId) =>
  defHttp.post({ url: `/bpm/process-task/urge/${instanceId}` });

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
 * 修改流程基础信息（名称/分类，仅影响新发起实例）
 * @param params
 */
export const updateProcessInfo = (data) =>
  defHttp.post({ url: Api.updateProcessInfo, data });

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

/**
 * 获取流程发起/办结/拒绝/超时趋势
 * @param days 近 N 日（默认 7）
 */
export const getMonitorTrend = (days = 7) =>
  defHttp.get({ url: `${Api.trend}?days=${days}` });

/**
 * 获取节点耗时/瓶颈分析
 * @param days 近 N 日（默认 30）
 */
export const getNodeDuration = (days = 30) =>
  defHttp.get({ url: `${Api.nodeDuration}?days=${days}` });

/**
 * 按 traceId 串联查询审计日志与触发器日志
 */
export const getTraceChain = (traceId: string) =>
  defHttp.get({ url: `${Api.trace}/${encodeURIComponent(traceId)}` });
