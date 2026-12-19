/**
 * 统一从 Everright formStructure 中提取主表单字段、明细表（子表单）容器及内部列字段、系统内置变量
 * 注：Everright 的 formStructure.fields 存储所有字段实体，而 subform.list 中可能存字符串 ID 或对象引用
 */

const SYSTEM_VARS = [
  { key: 'instanceId', label: '流程实例ID', type: 'system' },
  { key: 'startUserId', label: '发起人ID', type: 'system' },
  { key: 'startUserName', label: '发起人姓名', type: 'system' },
];

function collectSubformInnerIds(subformItem, fieldById) {
  const innerFields = [];
  const innerIdSet = new Set();
  const rows = Array.isArray(subformItem?.list) ? subformItem.list : [];
  rows.forEach((row) => {
    if (!Array.isArray(row)) return;
    row.forEach((block) => {
      const cols = Array.isArray(block?.columns) ? block.columns : [block];
      cols.forEach((col) => {
        const colObj = typeof col === 'string' ? fieldById.get(col) : col;
        if (colObj && (colObj.key || colObj.id)) {
          const id = colObj.id || colObj.key;
          if (!innerIdSet.has(id)) {
            innerIdSet.add(id);
            innerFields.push(colObj);
          }
        }
      });
    });
  });
  return { innerFields, innerIdSet };
}

/**
 * 提取结构化分组，供 FlowFieldSelect 渲染
 * @param {Object} formStructure 表单结构 JSON 对象
 * @param {Object} options { includeSubformCols, includeSubformContainers, includeSystemVars }
 */
export function extractFormFieldGroups(formStructure, options = {}) {
  const {
    includeSubformCols = true,
    includeSubformContainers = false,
    includeSystemVars = true,
  } = options;

  const fields = Array.isArray(formStructure?.fields) ? formStructure.fields : [];
  const fieldById = new Map();
  fields.forEach((f) => {
    if (f?.id) fieldById.set(f.id, f);
    if (f?.key) fieldById.set(f.key, f);
  });

  const mainFields = [];
  const subformContainers = [];
  const subformGroups = [];
  const subformChildIds = new Set();
  const seenKeys = new Set();

  // 第一遍：识别所有明细表（subform）及其内部列字段
  fields.forEach((item) => {
    if (!item || item.type !== 'subform') return;
    const subKey = item.key || item.id;
    const subLabel = item.label || '明细表';
    if (subKey && !seenKeys.has(`sub:${subKey}`)) {
      seenKeys.add(`sub:${subKey}`);
      subformContainers.push({
        id: item.id || subKey,
        key: subKey,
        label: subLabel,
        type: 'subform',
      });
    }
    const { innerFields, innerIdSet } = collectSubformInnerIds(item, fieldById);
    innerIdSet.forEach((id) => subformChildIds.add(id));
    if (innerFields.length) {
      subformGroups.push({
        label: `明细表：${subLabel}`,
        options: innerFields.map((col) => {
          const colKey = col.key || col.id;
          return {
            id: col.id || colKey,
            key: `${subKey}.${colKey}`,
            rawKey: colKey,
            label: `${subLabel} / ${col.label || colKey}`,
            type: col.type || 'field',
          };
        }),
      });
    }
  });

  // 第二遍：提取主表单普通字段（排除 subform 容器、装饰组件及其内部列）
  const DECORATIVE_TYPES = new Set(['divider', 'html', 'iframe', 'spacer', 'button', 'title', 'image', 'text']);
  fields.forEach((item) => {
    if (!item || item.type === 'subform' || DECORATIVE_TYPES.has(item.type)) return;
    const fieldId = item.id || item.key;
    const fieldKey = item.key || item.id;
    if (!fieldKey || subformChildIds.has(fieldId) || subformChildIds.has(fieldKey)) {
      return;
    }
    if (!seenKeys.has(fieldKey)) {
      seenKeys.add(fieldKey);
      mainFields.push({
        id: fieldId,
        key: fieldKey,
        label: item.label || fieldKey,
        type: item.type || 'field',
      });
    }
  });

  const groups = [];
  if (mainFields.length) {
    groups.push({ label: '主表单字段', options: mainFields });
  }
  if (includeSubformContainers && subformContainers.length) {
    groups.push({ label: '明细表（子表单）', options: subformContainers });
  }
  if (includeSubformCols && subformGroups.length) {
    groups.push(...subformGroups);
  }
  if (includeSystemVars) {
    groups.push({ label: '系统内置变量', options: SYSTEM_VARS });
  }
  return groups;
}

/**
 * 扁平提取全部字段（不含系统变量）
 */
export function extractFlatFormFields(formStructure, includeSubformCols = true) {
  const groups = extractFormFieldGroups(formStructure, {
    includeSubformCols,
    includeSubformContainers: false,
    includeSystemVars: false,
  });
  return groups.flatMap((g) => g.options);
}

/**
 * 仅提取明细表（子表单）容器列表，供「按明细表行裂变」选择
 */
export function extractSubformContainers(formStructure) {
  const groups = extractFormFieldGroups(formStructure, {
    includeSubformCols: false,
    includeSubformContainers: true,
    includeSystemVars: false,
  });
  return groups.find((g) => g.label === '明细表（子表单）')?.options || [];
}

/**
 * 仅提取人员/员工选择组件，供「按人员多选裂变」选择
 */
export function extractUserSelectFields(formStructure) {
  const fields = Array.isArray(formStructure?.fields) ? formStructure.fields : [];
  return fields
    .filter((f) => f && (f.type === 'selectUser' || (f.type === 'select' && f.options?.renderType === 2)))
    .map((f) => ({
      id: f.id || f.key,
      key: f.key || f.id,
      label: f.label || f.key || '员工',
      type: f.type,
    }));
}

/**
 * 构建 字段key -> 中文label 的映射（包含主表单、明细表列字段与系统变量），
 * 用于节点摘要、条件文案回显时避免出现空白或原始 key。
 */
export function extractFieldLabelMap(formStructure) {
  const map = {};
  extractFormFieldGroups(formStructure, { includeSubformCols: true, includeSystemVars: true }).forEach((group) => {
    (group.options || []).forEach((opt) => {
      if (!opt) return;
      if (opt.key && !map[opt.key]) map[opt.key] = opt.label || opt.key;
      if (opt.rawKey && !map[opt.rawKey]) map[opt.rawKey] = opt.label || opt.rawKey;
    });
  });
  return map;
}
