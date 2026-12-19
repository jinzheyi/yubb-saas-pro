/**
 * 节点 extendConfig 的不可变合并工具。
 *
 * 背景：历史上多个节点抽屉在 show()/save() 里直接写 `form.extendConfig = { ... }`，
 * 会把其它节点/其它面板写入的键（triggerConfig / matrixConfig / preHandlers / postHandlers 等）
 * 整体覆盖丢失。所有对 extendConfig 的修改都必须走这里，只增量 patch 自己负责的键。
 */

/**
 * 以不可变方式把 patch 合并进 target.extendConfig，并回写到 target 上。
 * @param {Object} target 节点配置对象（通常是组件内的 form）
 * @param {Object} patch 需要写入/覆盖的键值
 * @returns {Object} 合并后的 extendConfig
 */
export function patchExtendConfig(target, patch) {
  if (!target || typeof target !== 'object') {
    return {};
  }
  const base =
    target.extendConfig && typeof target.extendConfig === 'object' && !Array.isArray(target.extendConfig)
      ? target.extendConfig
      : {};
  target.extendConfig = { ...base, ...(patch || {}) };
  return target.extendConfig;
}

/**
 * 返回合并后的新对象，不修改 target。
 * @param {Object} base 原 extendConfig
 * @param {Object} patch 增量键值
 */
export function mergeExtendConfig(base, patch) {
  const safeBase = base && typeof base === 'object' && !Array.isArray(base) ? base : {};
  return { ...safeBase, ...(patch || {}) };
}

/**
 * 读取 extendConfig 中某个键，不存在时返回默认值。
 */
export function getExtendConfig(target, key, defaultValue) {
  const cfg = target && typeof target === 'object' ? target.extendConfig : null;
  if (!cfg || typeof cfg !== 'object') {
    return defaultValue;
  }
  return cfg[key] === undefined ? defaultValue : cfg[key];
}

/**
 * 生成可读且唯一的节点 key。运维界面不再暴露 nodeKey 输入框。
 * 格式：node_<type>_<时间戳36进制><随机2位>，仅在节点缺失 key 时生成。
 */
export function generateNodeKey(type) {
  const seq = Date.now().toString(36);
  const rand = Math.floor(Math.random() * 1296)
    .toString(36)
    .padStart(2, '0');
  return `node_${type}_${seq}${rand}`;
}

/**
 * 为节点树（含 conditionNodes / parallelNodes / inclusiveNodes / routeNodes 及 childNode）补齐缺失的 nodeKey。
 * 返回是否存在补充动作，便于调用方判断是否要回写。
 */
export function ensureNodeKeys(node) {
  if (!node || typeof node !== 'object') {
    return false;
  }
  let changed = false;
  const visit = (n) => {
    if (!n || typeof n !== 'object') return;
    if (!n.nodeKey) {
      n.nodeKey = generateNodeKey(n.type ?? 'x');
      changed = true;
    }
    ['conditionNodes', 'parallelNodes', 'inclusiveNodes'].forEach((key) => {
      if (Array.isArray(n[key])) {
        n[key].forEach((child) => visit(child));
      }
    });
    // routeNodes 上的 nodeKey 是「跳转目标节点」的引用，不能当作自身标识重新生成
    if (Array.isArray(n.routeNodes)) {
      n.routeNodes.forEach((route) => {
        if (route && route.childNode) visit(route.childNode);
      });
    }
    if (n.childNode) visit(n.childNode);
  };
  visit(node);
  return changed;
}
