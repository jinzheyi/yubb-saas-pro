const LOGIC_TYPE_LABEL = {
  visible: '显示/隐藏逻辑',
  required: '必填逻辑',
  readOnly: '只读逻辑',
  validation: '校验逻辑',
  setValue: '赋值逻辑',
};

/** 字段子容器：与 utils/field.js deepTraversal 的遍历口径保持一致 */
const CHILD_CONTAINERS = (node) => {
  if (!node || typeof node !== 'object') return [];
  if (node.type === 'subform') return node.list?.[0] ? [node.list[0]] : [];
  return node.list || node.rows || node.columns || node.children || [];
};

/**
 * 全画布字段收集（含明细表/子表单子字段），用于字段 Key 查重与字段总览。
 * state.fields 由画布渲染时逐节点登记（addField），是全量字段的可靠来源。
 */
export const collectAllFields = (state) => {
  const seen = new Set();
  const out = [];
  const walk = (node) => {
    if (!node || typeof node !== 'object') return;
    if (seen.has(node.id)) return;
    seen.add(node.id);
    out.push({ id: node.id, key: node.key, label: node.label, type: node.type });
    const children = CHILD_CONTAINERS(node);
    if (Array.isArray(children)) children.forEach(walk);
  };
  (state?.fields || []).forEach(walk);
  return out;
};

/**
 * 全画布字段 Key 查重：返回 key -> 重复字段数组（只含出现 ≥2 次的 key）。
 */
export const findFieldKeyDuplicates = (state) => {
  const groups = new Map();
  collectAllFields(state).forEach((f) => {
    const k = String(f.key ?? '').trim();
    if (!k) return;
    if (!groups.has(k)) groups.set(k, []);
    groups.get(k).push(f);
  });
  const dup = new Map();
  groups.forEach((list, k) => {
    if (list.length > 1) dup.set(k, list);
  });
  return dup;
};


const escapeReg = (s) => String(s).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

const fieldIdentifiers = (node) => {
  if (!node) return [];
  return [node.key, node.id]
    .filter((v) => v !== undefined && v !== null && String(v).trim() !== '')
    .map((v) => String(v));
};

/**
 * 收集字段在设计器内的引用位置（数据联动 / 公式字段 / 表单逻辑）。
 * 返回可读的引用描述数组，用于删除字段与修改 key 前的风险提示。
 */
export const collectFieldReferences = (state, node) => {
  const refs = [];
  if (!state || !node) return refs;
  const keys = fieldIdentifiers(node);
  if (!keys.length) return refs;

  // 1. 数据联动（数据源增强）
  (state.dataSources || []).forEach((rule, idx) => {
    const ruleName = rule?.name || rule?.id || `规则 ${idx + 1}`;
    if (Array.isArray(rule?.watchFields) && rule.watchFields.some((k) => keys.includes(String(k)))) {
      refs.push(`数据联动「${ruleName}」监听字段`);
    }
    if (rule?.paramMapping && typeof rule.paramMapping === 'object') {
      Object.entries(rule.paramMapping).forEach(([param, raw]) => {
        if (typeof raw !== 'string') return;
        const match = raw.match(/^\$\{form\.([^}]+)\}$/);
        if (match && keys.includes(match[1].trim())) {
          refs.push(`数据联动「${ruleName}」入参 ${param}`);
        }
      });
    }
    if (rule?.resultMapping && typeof rule.resultMapping === 'object') {
      Object.entries(rule.resultMapping).forEach(([resKey, target]) => {
        if (target !== undefined && target !== null && keys.includes(String(target))) {
          refs.push(`数据联动「${ruleName}」回写目标字段（${resKey}）`);
        }
      });
    }
  });

  // 2. 公式字段
  (state.fields || []).forEach((f) => {
    if (f?.type !== 'formula' || typeof f?.options?.expression !== 'string') return;
    const hit = keys.some((k) => new RegExp(`\\{\\s*${escapeReg(k)}(?=\\s*[.}])`).test(f.options.expression));
    if (hit) {
      refs.push(`公式字段「${f.label || f.key || f.id}」计算公式`);
    }
  });

  // 3. 表单逻辑（显隐 / 必填 / 只读 / 校验 / 赋值）
  if (state.logic && typeof state.logic === 'object') {
    Object.entries(state.logic).forEach(([type, rules]) => {
      if (!Array.isArray(rules)) return;
      const label = LOGIC_TYPE_LABEL[type] || `${type} 逻辑`;
      const matched = rules.some((rule) => keys.some((k) => JSON.stringify(rule).includes(`"${k}"`)));
      if (matched) {
        refs.push(`表单逻辑「${label}」`);
      }
    });
  }

  return Array.from(new Set(refs));
};

/**
 * 字段 key 改名后，同步更新设计器内可迁移的引用（数据联动 / 公式 / 表单逻辑）。
 * 返回更新的引用处数。
 */
export const renameFieldKeyReferences = (state, oldKey, newKey) => {
  if (!state || !oldKey || !newKey || String(oldKey) === String(newKey)) return 0;
  const oldStr = String(oldKey);
  const newStr = String(newKey);
  let changed = 0;

  // 1. 数据联动
  (state.dataSources || []).forEach((rule) => {
    if (!rule) return;
    if (Array.isArray(rule.watchFields)) {
      rule.watchFields = rule.watchFields.map((k) => {
        if (String(k) === oldStr) {
          changed += 1;
          return newStr;
        }
        return k;
      });
    }
    if (rule.paramMapping && typeof rule.paramMapping === 'object') {
      Object.keys(rule.paramMapping).forEach((param) => {
        const raw = rule.paramMapping[param];
        if (typeof raw !== 'string') return;
        const next = raw.replace(new RegExp(`^(\\$\\{form\\.)${escapeReg(oldStr)}(\\})$`), `$1${newStr}$2`);
        if (next !== raw) {
          rule.paramMapping[param] = next;
          changed += 1;
        }
      });
    }
    if (rule.resultMapping && typeof rule.resultMapping === 'object') {
      Object.keys(rule.resultMapping).forEach((resKey) => {
        if (String(rule.resultMapping[resKey]) === oldStr) {
          rule.resultMapping[resKey] = newStr;
          changed += 1;
        }
      });
    }
  });

  // 2. 公式字段表达式
  (state.fields || []).forEach((f) => {
    if (f?.type !== 'formula' || typeof f?.options?.expression !== 'string') return;
    const next = f.options.expression.replace(new RegExp(`\\{\\s*${escapeReg(oldStr)}(?=\\s*[.}])`, 'g'), `{${newStr}`);
    if (next !== f.options.expression) {
      f.options.expression = next;
      changed += 1;
    }
  });

  // 3. 表单逻辑中的字段标识
  if (state.logic && typeof state.logic === 'object') {
    const json = JSON.stringify(state.logic);
    const replaced = json.replace(new RegExp(`"${escapeReg(oldStr)}"`, 'g'), `"${newStr}"`);
    if (replaced !== json) {
      try {
        const parsed = JSON.parse(replaced);
        Object.keys(parsed).forEach((type) => {
          state.logic[type] = parsed[type];
        });
        changed += 1;
      } catch (e) {
        // 逻辑结构异常时不迁移，保留原值
      }
    }
  }

  return changed;
};
