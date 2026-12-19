/**
 * 运维干预审计：把变更前/变更后的 JSON 快照转换为字段级 diff，便于运维直接看懂改了什么。
 * 纯函数，供流程监控页与单测复用。
 */

const MAX_DEPTH = 3;

const parseSnapshot = (raw) => {
  if (raw === null || raw === undefined || raw === '') return {};
  if (typeof raw === 'object') return raw;
  if (typeof raw !== 'string') return {};
  const text = raw.trim();
  if (!text) return {};
  try {
    const parsed = JSON.parse(text);
    return parsed && typeof parsed === 'object' ? parsed : { value: parsed };
  } catch (e) {
    return { raw: text };
  }
};

const formatValue = (value) => {
  if (value === undefined || value === null) return '';
  if (typeof value === 'object') {
    try {
      return JSON.stringify(value);
    } catch (e) {
      return String(value);
    }
  }
  if (typeof value === 'boolean') return value ? '是' : '否';
  return String(value);
};

const flatten = (obj, prefix, depth, out) => {
  if (!obj || typeof obj !== 'object' || Array.isArray(obj)) return;
  Object.keys(obj).forEach((key) => {
    const value = obj[key];
    const path = prefix ? `${prefix}.${key}` : key;
    const isPlainObject = value && typeof value === 'object' && !Array.isArray(value);
    if (isPlainObject && depth < MAX_DEPTH) {
      flatten(value, path, depth + 1, out);
    } else {
      out[path] = formatValue(value);
    }
  });
};

/**
 * @param {string|object} beforeJson 变更前快照
 * @param {string|object} afterJson 变更后快照
 * @returns {Array<{field: string, before: string, after: string, changed: boolean}>}
 */
export function buildAuditDiff(beforeJson, afterJson) {
  const beforeFlat = {};
  const afterFlat = {};
  flatten(parseSnapshot(beforeJson), '', 0, beforeFlat);
  flatten(parseSnapshot(afterJson), '', 0, afterFlat);
  const fields = Array.from(new Set([...Object.keys(beforeFlat), ...Object.keys(afterFlat)]));
  const rows = fields.map((field) => {
    const before = beforeFlat[field] ?? '';
    const after = afterFlat[field] ?? '';
    return { field, before, after, changed: before !== after };
  });
  // 有变更的字段排前面，便于快速定位
  return rows.sort((a, b) => Number(b.changed) - Number(a.changed));
}

/**
 * 仅返回发生变化的字段数量
 */
export function countAuditChanges(beforeJson, afterJson) {
  return buildAuditDiff(beforeJson, afterJson).filter((row) => row.changed).length;
}
