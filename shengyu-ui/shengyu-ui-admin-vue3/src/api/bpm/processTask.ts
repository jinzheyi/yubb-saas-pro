import { defHttp } from '@/config/axios/defHttpCompat';
import { AxiosPromise } from 'axios';

// apiUrl
const api = {
  pagePendingClaim: '/bpm/process-task/page-pending-claim',
  pagePendingApproval: '/bpm/process-task/page-pending-approval',
  pageMyReceived: '/bpm/process-task/page-my-received',
  pageMyApplication: '/bpm/process-task/page-my-application',
  pageApproved: '/bpm/process-task/page-approved',
  pageAllFlow:'/bpm/process-instance/page',
  listHisTask: '/bpm/process-task/list-his-task', // todo废弃了
  consentTask: '/bpm/process-task/consent', // 审批同意
  rejectionTask: '/bpm/process-task/rejection', // 审批驳回
  refuseTask: '/bpm/process-task/refuse', // 审批拒绝 
  reviewTask: '/bpm/process-task/comment', // 评论审批
  appendNode: '/bpm/process-task/append-node', // 加签审批
  taskActors: '/bpm/process-task/actors', // 当前任务审批人列表（减签）
  removeActor: '/bpm/process-task/remove-actor', // 减签审批
  transfer: '/bpm/process-task/transfer', // 转交任务
  claimProcess: '/bpm/process-task/claim', // 认领任务
  revokeProcess: '/bpm/process-task/revoke', // 撤回任务
  previousNodeName: '/bpm/process-task/previous-nodes', // 以前节点名称列表
  processTaskJump: '/bpm/process-task/jump', // 跳到指定节点任务
  countTask: '/bpm/process-task/count-pending-approval', // 我的待办数量
  urgeProcess: '/bpm/process-task/urge', // 催办
  earlyReleaseTimer: '/bpm/process-task/timer/early-release', // 定时/延迟节点提前放行
  nextNodes: '/bpm/process-task/next-nodes', // 获取下一个节点列表
  deleteFlow: '/bpm/process-instance/remove',//删除流程
  reclaim: '/bpm/process-task/reclaim', //收回
  transferMonitor: '/bpm/process-instance-monitor/transfer'//流程监控转交
};

// 待认领任务分页列表
export function processTaskPagePendingClaimApi(data: any) {
  return defHttp.request({
    url: api.pagePendingClaim,
    method: 'post',
    data,
  });
}

// 待审批任务分页列表
export function processTaskPagePendingApprovalApi(data: any) {
  return defHttp.request({
    url: api.pagePendingApproval,
    method: 'post',
    data,
  });
}

// 我收到的任务分页列表
export function processTaskPageMyReceivedApi(data: any) {
  return defHttp.request({
    url: api.pageMyReceived,
    method: 'post',
    data,
  });
}

// 我的申请任务分页列表
export function processTaskPageMyApplicationApi(data: any) {
  const isMobileHost = Boolean((window as any).__BPM_MOBILE_AUTH__);
  return defHttp.request({
    url: isMobileHost ? '/bpm/my-application/page' : api.pageMyApplication,
    method: 'post',
    data,
  });
}

// 已审批任务分页列表
export function processTaskPageApprovedApi(data: any) {
  const isMobileHost = Boolean((window as any).__BPM_MOBILE_AUTH__);
  return defHttp.request({
    url: isMobileHost ? '/bpm/approved/page' : api.pageApproved,
    method: 'post',
    data,
  });
}
// 全部流程分页列表
export function processTaskPageAllFlowApi(data: any) {
  return defHttp.request({
    url: api.pageAllFlow,
    method: 'post',
    data,
  });
}

// todo废弃了
export function processTaskListHisTaskApi(instanceId: string) {
  return defHttp.request({
    url: `${api.listHisTask}/${instanceId}`,
    method: 'post',
  });
}

const createIdempotencyHeaders = () => {
  const key = typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
    ? crypto.randomUUID()
    : `${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
  return { 'X-Idempotency-Key': key };
};

// 审批同意
export function processConsentTaskApi(data: any) {
  return defHttp.request({
    url: api.consentTask,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 审批驳回
export function processRejectionTaskApi(data: any) {
  return defHttp.request({
    url: api.rejectionTask,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}
// 审批拒绝
export function processRefuseTaskTaskApi(data: any) {
  return defHttp.request({
    url: api.refuseTask,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 评论审批
export function processReviewTaskApi(data: any) {
  return defHttp.request({
    url: api.reviewTask,
    method: 'post',
    data,
  });
}

// 收回
export function reclaim(data: any) {
  return defHttp.request({
    url: api.reclaim,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 加签审批
export function processAppendNodeApi(data: any) {
  return defHttp.request({
    url: api.appendNode,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 查询当前任务审批人列表（用于减签）
export function processTaskActorsApi(taskId: string | number) {
  return defHttp.request({
    url: `${api.taskActors}/${taskId}`,
    method: 'get',
  });
}

// 减签审批
export function processRemoveActorApi(data: {
  taskId: string | number;
  actorIds: string[];
  content?: string;
  fileArgs?: any[];
}) {
  return defHttp.request({
    url: api.removeActor,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 转交审批
export function processTransferApi(data: any) {
  return defHttp.request({
    url: api.transfer,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 流程监控转交审批
export function transferMonitor(data: any) {
  return defHttp.request({
    url: api.transferMonitor,
    method: 'post',
    data,
  });
}

// 查看审批信息
export function processTaskApprovalInfo(data: any) {
  return defHttp.request({
    url: `/bpm/process-task/approval-info`,
    method: 'post',
    data,
  });
}

// 认领任务
export function earlyReleaseTimerApi(taskId: string) {
  return defHttp.request({
    url: `${api.earlyReleaseTimer}/${taskId}`,
    method: 'post',
  });
}

export function processClaimTaskApi(taskId: string) {
  return defHttp.request({
    url: `${api.claimProcess}-${taskId}`,
    method: 'post',
  });
}

// 撤回任务
export function processRevokeTaskApi(data: any) {
  return defHttp.request({
    url: `${api.revokeProcess}`,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 以前节点名称列表
export function processPreviousNodeNameApi(taskId: string) {
  return defHttp.request({
    url: `${api.previousNodeName}/${taskId}`,
    method: 'post',
  });
}

// 跳到指定节点任务
export function processTaskJumpApi(data: any) {
  return defHttp.request({
    url: `${api.processTaskJump}`,
    method: 'post',
    data,
    headers: createIdempotencyHeaders(),
  });
}

// 待办数量
export function countTaskApi() {
  return defHttp.request({
    url: api.countTask,
    method: 'post',
  });
}

export function progressUrgeApi(data: any) {
  return defHttp.request({
    url: `${api.urgeProcess}/${data}`,
    method: 'post',
  });
}

export function batchExecuteTaskApi(data: { taskIds: any[]; action: 'agree' | 'reject'; opinion?: string }) {
  return defHttp.post({
    url: '/bpm/process-task/batch-execute',
    data,
    headers: createIdempotencyHeaders(),
  });
}

export function nextNodesApi(data: any) {
  return defHttp.request({
    url: `${api.nextNodes}`,
    method: 'post',
    data,
  });
}

//删除流程
export function deleteFlow(data: any) {
  return defHttp.request({
    url: api.deleteFlow,
    method: 'post',
    data,
  });
}

export default {
  processTaskPageMyApplicationApi,
  processTaskPageApprovedApi,
  processTaskListHisTaskApi,
  processConsentTaskApi,
  processRejectionTaskApi,
  processReviewTaskApi,
  processTaskApprovalInfo,
  processAppendNodeApi,
  processTaskActorsApi,
  processRemoveActorApi,
  processTransferApi,
  processClaimTaskApi,
  processRevokeTaskApi,
  processPreviousNodeNameApi,
  processTaskJumpApi,
  countTaskApi,
  progressUrgeApi,
  batchExecuteTaskApi,
  nextNodesApi,
  processTaskPageAllFlowApi,
  deleteFlow
};
