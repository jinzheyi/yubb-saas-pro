/**
 * 流程模型版本差异对比（纯函数，供历史版本对比弹窗与单测使用）
 * 输入为 process.modelContent 字符串或对象，兼容 { nodeConfig: root } 与直接 root 两种结构。
 */

const NODE_TYPE_LABEL = {
  0: '发起人',
  1: '审批人',
  2: '抄送人',
  3: '条件分支',
  4: '路由分支',
  5: '子流程',
  6: '延迟等待',
  7: '触发器',
  8: '并行分支',
  9: '汇聚分支',
  23: '路由分支',
  30: '自动通过',
  31: '自动拒绝',
  '-1': '结束',
};

function parseModel(model) {
  if (!model) return null;
  if (typeof model === 'object') return model?.nodeConfig || model;
  try {
    const parsed = JSON.parse(model);
    return parsed?.nodeConfig || parsed || null;
  } catch {
    return null;
  }
}

function summarizeConditions(conditionList) {
  if (!Array.isArray(conditionList) || !conditionList.length) return '';
  return conditionList
    .map((group) =>
      (Array.isArray(group) ? group : [])
        .map((c) => `${c?.label || c?.field || ''}${c?.operator || ''}${c?.value ?? ''}`)
        .join(' 且 ')
    )
    .join(' 或 ');
}

function summarizeAssignees(list) {
  if (!Array.isArray(list) || !list.length) return '';
  return list
    .map((a) => a?.name || a?.label || a?.id || a?.nodeName || '')
    .filter(Boolean)
    .join('、');
}

function summarizeNode(node) {
  const ext = node?.extendConfig || {};
  const formConfig = Array.isArray(ext.formConfig) ? ext.formConfig : [];
  const handlers = [
    ...(Array.isArray(ext.handlers) ? ext.handlers : []),
    ...(Array.isArray(ext.preHandlers) ? ext.preHandlers.map((h) => ({ ...h, _phase: '前置' })) : []),
    ...(Array.isArray(ext.postHandlers) ? ext.postHandlers.map((h) => ({ ...h, _phase: '后置' })) : []),
  ];
  const trigger = ext.triggerConfig || ext.trigger || null;
  const subProcessVal =
    node?.callProcess ||
    (ext.subProcessConfig ? JSON.stringify(ext.subProcessConfig) : '') ||
    (node?.processId ? String(node.processId) : '');
  return {
    nodeName: node?.nodeName || '',
    type: NODE_TYPE_LABEL[String(node?.type)] || String(node?.type ?? ''),
    assignees: summarizeAssignees(node?.nodeAssigneeList),
    setType: node?.setType ?? '',
    condition: summarizeConditions(node?.conditionList),
    formConfig: formConfig
      .map((f) => `${f?.label || f?.id}:${f?.opera ?? ''}${f?.required ? '!' : ''}`)
      .join(','),
    handlers: handlers
      .map((h) => `${h?._phase ? `[${h._phase}]` : ''}${h?.label || h?.actionCode || h?.type || ''}(${h?.actionCode || h?.type || ''})`)
      .join(','),
    trigger: trigger ? JSON.stringify(trigger) : '',
    subProcess: subProcessVal,
    allowSelection: node?.allowSelection ? '1' : '',
  };
}

function collectNodes(root) {
  const map = new Map();
  const order = [];
  const walk = (node) => {
    if (!node || typeof node !== 'object') return;
    const key = String(node.nodeKey ?? node.id ?? `${node.type}_${node.nodeName || ''}`);
    if (node.nodeKey !== undefined && node.nodeKey !== null && !map.has(key)) {
      map.set(key, node);
      order.push(key);
    }
    if (Array.isArray(node.conditionNodes)) node.conditionNodes.forEach(walk);
    if (Array.isArray(node.parallelNodes)) node.parallelNodes.forEach(walk);
    if (Array.isArray(node.inclusiveNodes)) node.inclusiveNodes.forEach(walk);
    if (Array.isArray(node.routeNodes)) node.routeNodes.forEach(walk);
    if (node.childNode) walk(node.childNode);
  };
  walk(root);
  return { map, order };
}

const FIELD_LABELS = {
  nodeName: '节点名称',
  type: '节点类型',
  assignees: '审批/抄送人',
  setType: '审批人类型',
  condition: '流转条件',
  formConfig: '表单权限',
  handlers: '处理器',
  trigger: '触发器',
  subProcess: '子流程',
  allowSelection: '允许自选',
};

export function buildProcessDiff(baseModel, targetModel) {
  const baseRoot = parseModel(baseModel);
  const targetRoot = parseModel(targetModel);
  const base = collectNodes(baseRoot);
  const target = collectNodes(targetRoot);
  const keys = [];
  const seen = new Set();
  [...target.order, ...base.order].forEach((k) => {
    if (!seen.has(k)) {
      seen.add(k);
      keys.push(k);
    }
  });

  const rows = [];
  keys.forEach((key) => {
    const beforeNode = base.map.get(key);
    const afterNode = target.map.get(key);
    if (!beforeNode) {
      rows.push({
        nodeKey: key,
        nodeName: afterNode?.nodeName || key,
        changeType: 'added',
        changes: [{ field: '节点', label: '节点', before: '（无）', after: summarizeNode(afterNode).nodeName }],
      });
      return;
    }
    if (!afterNode) {
      rows.push({
        nodeKey: key,
        nodeName: beforeNode?.nodeName || key,
        changeType: 'removed',
        changes: [{ field: '节点', label: '节点', before: summarizeNode(beforeNode).nodeName, after: '（已删除）' }],
      });
      return;
    }
    const before = summarizeNode(beforeNode);
    const after = summarizeNode(afterNode);
    const changes = [];
    Object.keys(FIELD_LABELS).forEach((field) => {
      if (String(before[field] ?? '') !== String(after[field] ?? '')) {
        changes.push({
          field,
          label: FIELD_LABELS[field],
          before: before[field] || '（空）',
          after: after[field] || '（空）',
        });
      }
    });
    if (changes.length) {
      rows.push({
        nodeKey: key,
        nodeName: after.nodeName || key,
        changeType: 'changed',
        changes,
      });
    }
  });

  // 变更节点优先展示：新增/修改/删除，其余按原顺序
  const weight = { added: 0, changed: 1, removed: 2 };
  rows.sort((a, b) => weight[a.changeType] - weight[b.changeType]);

  return {
    rows,
    summary: {
      added: rows.filter((r) => r.changeType === 'added').length,
      changed: rows.filter((r) => r.changeType === 'changed').length,
      removed: rows.filter((r) => r.changeType === 'removed').length,
    },
  };
}

export function formatProcessDiffText(diff) {
  if (!diff || !diff.rows?.length) return '两个版本结构一致';
  const { added, changed, removed } = diff.summary;
  return `新增 ${added} 个节点，修改 ${changed} 个节点，删除 ${removed} 个节点`;
}
