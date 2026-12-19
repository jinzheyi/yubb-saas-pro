/**
 * 流程监控可观测性纯函数（指标口径提示 / 耗时格式化 / 趋势柱状数据 / 积压告警 / 节点耗时排序），
 * 供监控页面与前端纯逻辑单测复用，不依赖任何第三方库。
 */

export const METRIC_TIPS = {
  running: '运行中实例：当前处于审批中（instance_state=0）的流程实例数。',
  runningOverdue: '在途逾期：审批中且当前时间已超过期望完成时间（expire_time）的实例数。',
  timeout: '超时/逾期：已超时结束（instance_state=4）与审批中已逾期实例数之和；点击卡片可按超时筛选列表。',
  triggerError: '触发器异常：存在失败待重试或彻底失败触发器日志的流程实例数（按 instance_id 去重）。',
  triggerSuccessRate: '触发器成功率 = 执行成功 ÷（成功 + 失败待重试 + 彻底失败），不含执行中记录。',
  completed: '已办结：审批通过（instance_state=1）的流程实例数；点击卡片可按状态筛选。',
  avgDuration: '平均耗时：最近 200 条已通过实例从发起到办结的平均耗时（分钟）。',
  autoPassRate: '自动通过率 = 自动通过（task_type=30）或自动完成（task_state=8）任务数 ÷ 已办结审批任务数（完成/拒绝/超时/终止/自动）。',
  nodeDuration: '节点耗时：按节点聚合近 N 日已办结的审批/主办任务耗时，平均耗时越高越可能是流程瓶颈。',
  trend: '趋势：按自然日统计新发起、审批通过、拒绝、超时结束的实例数（近 7 日）。',
};

export function formatDurationMinutes(minutes) {
  const n = Number(minutes);
  if (!Number.isFinite(n) || n <= 0) return '0 分钟';
  if (n < 60) return `${n >= 10 ? Math.round(n) : n.toFixed(1)} 分钟`;
  const hours = Math.floor(n / 60);
  const mins = Math.round(n % 60);
  return mins > 0 ? `${hours} 小时 ${mins} 分` : `${hours} 小时`;
}

export function formatRate(rate) {
  const n = Number(rate);
  if (!Number.isFinite(n)) return '-';
  return `${n.toFixed(1)}%`;
}

export function buildTrendBars(trend) {
  const list = Array.isArray(trend) ? trend : [];
  const max = list.reduce(
    (m, item) => Math.max(m, Number(item?.startedCount) || 0, Number(item?.completedCount) || 0),
    0,
  );
  return list.map((item) => {
    const started = Number(item?.startedCount) || 0;
    const completed = Number(item?.completedCount) || 0;
    const date = String(item?.date || '');
    return {
      date,
      shortDate: date.length >= 10 ? date.slice(5) : date,
      startedCount: started,
      completedCount: completed,
      rejectedCount: Number(item?.rejectedCount) || 0,
      timeoutCount: Number(item?.timeoutCount) || 0,
      startedHeight: max > 0 && started > 0 ? Math.max(6, Math.round((started / max) * 100)) : 0,
      completedHeight: max > 0 && completed > 0 ? Math.max(6, Math.round((completed / max) * 100)) : 0,
    };
  });
}

export function buildMonitorAlerts(metrics) {
  const alerts = [];
  if (!metrics) return alerts;
  const overdue = Number(metrics.runningOverdueCount) || 0;
  const triggerError = Number(metrics.triggerErrorCount) || 0;
  const deadLetter = Number(metrics.triggerDeadLetterCount) || 0;
  if (overdue > 0) {
    alerts.push({
      level: 'warning',
      message: `存在 ${overdue} 个在途逾期实例，建议点击“超时/逾期”卡片筛选并跟进处理`,
    });
  }
  if (triggerError > 0) {
    alerts.push({
      level: 'error',
      message: `存在 ${triggerError} 个触发器异常实例${deadLetter > 0 ? `（其中死信 ${deadLetter} 条）` : ''}，请排查触发器日志并重试`,
    });
  }
  return alerts;
}

export function sortNodeDurations(list) {
  return [...(Array.isArray(list) ? list : [])].sort(
    (a, b) => (Number(b?.avgDurationMinutes) || 0) - (Number(a?.avgDurationMinutes) || 0),
  );
}
