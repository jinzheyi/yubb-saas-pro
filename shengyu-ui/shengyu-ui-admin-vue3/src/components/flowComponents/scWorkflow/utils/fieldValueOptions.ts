/**
 * 条件/规则取值选项解析器（条件分支、触发器规则共用）
 *
 * 统一三类选项来源：
 *  1. 静态选项（formStructure.data[dataKey].list 或 field.options.options）
 *  2. 字典（selectDict + dictCode，模块级缓存）
 *  3. 数据源（options.optionSource === 'datasource' + dsCode）——复用
 *     packages/hooks/use-options-source 的 reactive 缓存，首次同步返回空数组，
 *     异步拉取完成后 reactive 列表自动驱动 ConditionBuilder 重渲染。
 *
 * 由 branch/routeBranch/mergeBranch/HandlerRuleDialog 通过
 * ConditionBuilder 的 options-provider 注入，一处实现全场景生效。
 */
import { reactive } from 'vue';
import dictApi from '@/api/bpm/system/dict';
import { ensureDynamicOptions } from '@/components/flowComponents/packages/hooks/use-options-source';

const dictOptionsCache = reactive<Record<string, Array<{ label: string; value: string }>>>({});

const ensureDictOptionsLoaded = (dictCode?: string) => {
  if (!dictCode || dictOptionsCache[dictCode]) return;
  dictOptionsCache[dictCode] = [];
  dictApi
    .dictListSelectOptionApi(dictCode)
    .then((list: any[]) => {
      dictOptionsCache[dictCode] = (list || []).map((item: any) => ({
        label: String(item.title ?? item.label ?? item.content ?? item.value),
        value: String(item.content ?? item.value ?? item.title),
      }));
    })
    .catch(() => {});
};

/** 深度查找字段（含明细表/子表单子字段） */
const findFieldDeep = (fields: any[], fieldKey: string): any => {
  for (const f of fields || []) {
    if (!f || typeof f !== 'object') continue;
    if (f.key === fieldKey || f.id === fieldKey) return f;
    if (f.type === 'subform' && f.list?.[0]) {
      const hit = findFieldDeep(f.list[0], fieldKey);
      if (hit) return hit;
    }
    const nested = f.list || f.rows || f.columns || f.children;
    if (Array.isArray(nested)) {
      const hit = findFieldDeep(nested, fieldKey);
      if (hit) return hit;
    }
  }
  return null;
};

/**
 * 从表单结构解析某字段的取值选项（同步返回，数据源模式为响应式列表）。
 */
export const resolveFieldValueOptions = (formStructure: any, fieldKey: string): Array<{ label: string; value: string }> => {
  if (!fieldKey || !formStructure) return [];
  const fields: any[] = formStructure.fields || formStructure.list || [];
  const field = findFieldDeep(fields, fieldKey);
  if (!field) return [];

  // 1. 字典
  if (field.type === 'selectDict' && field.options?.dictCode) {
    ensureDictOptionsLoaded(field.options.dictCode);
    return dictOptionsCache[field.options.dictCode] || [];
  }

  // 2. 数据源动态选项（reactive 条目，异步填充后自动刷新视图）
  if (field.options?.optionSource === 'datasource' && field.options?.dsCode) {
    const entry = ensureDynamicOptions(field);
    return entry.list.map(({ label, value }) => ({ label: String(label), value: String(value) }));
  }

  // 3. 静态选项
  const dataKey = field.options?.dataKey || field.key || field.id;
  const dataNode = formStructure.data?.[dataKey];
  const rawList = Array.isArray(dataNode?.list)
    ? dataNode.list
    : Array.isArray(field.options?.options)
      ? field.options.options
      : [];
  return rawList
    .filter((item: any) => item && (item.value !== undefined || item.label !== undefined))
    .map((item: any) => ({
      label: String(item.label ?? item.title ?? item.value),
      value: String(item.value ?? item.content ?? item.label),
    }));
};

/**
 * 生成 ConditionBuilder / 触发器规则用的 optionsProvider。
 * formStructureGetter 支持动态取（分支节点抽屉打开时才加载表单结构）。
 */
export const createFieldValueOptionsProvider = (formStructureGetter: () => any) => {
  return (fieldKey: string) => resolveFieldValueOptions(formStructureGetter(), fieldKey);
};

/**
 * 把条件值翻译成选项文案（分支卡片条件摘要展示用）：
 * 多值（数组或逗号分隔）逐个映射，无选项或未匹配时原样返回。
 */
export const formatFieldValue = (formStructure: any, fieldKey: string, value: any): string => {
  if (value === undefined || value === null || String(value).trim() === '') return '';
  const rawList = Array.isArray(value) ? value.map((v) => String(v)) : String(value).split(',');
  const options = resolveFieldValueOptions(formStructure, fieldKey);
  if (!options.length) return rawList.map((v) => v.trim()).filter(Boolean).join(', ');
  const labelOf = (v: string) => {
    const hit = options.find((o) => String(o.value) === v.trim());
    return hit ? hit.label : v.trim();
  };
  return rawList.map(labelOf).filter(Boolean).join(', ');
};
