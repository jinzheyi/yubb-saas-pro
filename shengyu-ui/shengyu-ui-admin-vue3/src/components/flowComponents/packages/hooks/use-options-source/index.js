/**
 * 动态选项数据源（借鉴 @form-create/designer FetchConfig 思想）
 *
 * 让下拉类组件（select / radio / checkbox / cascader）的 options 支持从「数据源注册中心」动态取值，
 * 外部/内部 API 由后端 /bpm/datasource/execute 统一代理执行（规避跨域与鉴权问题）。
 *
 * options 约定（存在字段的 options 上）：
 *   optionSource:    'static'（默认，兼容存量） | 'datasource'
 *   dsCode:          数据源编码（/bpm/datasource/simple-list）
 *   dsResponsePath:  出参路径（如 data.list），后端已支持下钻；留空自动解包常见包装
 *   dsLabelField:    选项文字列（留空自动探测：label/name/title/text）
 *   dsValueField:    选项值列（留空自动探测：value/id/code/key）
 *
 * 设计要点：
 *  - 模块级 reactive 缓存（key = dsCode + 路径 + 字段映射），同一表单内多个实例/明细表共享一次请求；
 *  - TTL 缓存避免重复拉取，失败时 error 提示并降级为空列表（不阻塞表单填写）；
 *  - useProps 的 computed 内调用 ensureDynamicOptions 即可保持响应式。
 */
import { reactive } from 'vue';
import _ from 'lodash-es';
import bpmDataSourceApi from '@/api/bpm/datasource';

const CACHE_TTL_MS = 60 * 1000;
const ERROR_TTL_MS = 15 * 1000;

const LABEL_CANDIDATES = ['label', 'name', 'title', 'text', 'nickname', 'value'];
const VALUE_CANDIDATES = ['value', 'id', 'code', 'key', 'uuid'];

// 模块级共享缓存：{ [cacheKey]: { list, loading, error, fetchedAt, promise } }
const store = reactive({});
// 运行时流程上下文（由表单宿主组件通过 setDataSourceRuntimeContext 注入）：
// processInstanceId 用于后端解析 ${sys.startUserId}（流程发起人）等流程上下文变量；
// 发起单（无实例）由宿主清空上下文，后端按发起人=当前登录用户处理。
const runtimeContext = reactive({ processInstanceId: '' });
// 调试钩子（运维排查动态选项问题用）：window.__dsOptionsStore
if (typeof window !== 'undefined') {
  window.__dsOptionsStore = store;
}

/**
 * 表单宿主注入运行时流程上下文（审批详情/处理页在拿到 instanceId 时调用）。
 * @param {{ processInstanceId?: string | number }} context
 */
export function setDataSourceRuntimeContext(context) {
  runtimeContext.processInstanceId = context?.processInstanceId != null ? String(context.processInstanceId) : '';
}

/** 清空运行时流程上下文及动态选项缓存（发起单/离开详情页/切租户时调用，避免上下文与错误缓存串页） */
export function clearDataSourceRuntimeContext() {
  runtimeContext.processInstanceId = '';
  Object.keys(store).forEach((k) => {
    delete store[k];
  });
}

/** 当前注入的流程实例 ID（无则返回空串） */
export function getDataSourceRuntimeContext() {
  return { processInstanceId: runtimeContext.processInstanceId || '' };
}

/** 按「a.b.c」点号路径逐级下钻 JSON 对象；失败返回 null */
function digPath(data, path) {
  const p = String(path || '').trim();
  if (!p) return data;
  let cur = data;
  for (const seg of p.split('.')) {
    if (!seg) continue;
    if (cur && typeof cur === 'object' && !Array.isArray(cur) && cur[seg] !== undefined) {
      cur = cur[seg];
    } else {
      return null;
    }
  }
  return cur;
}

function normalizeRows(res, responsePath) {
  let rows = digPath(res, responsePath);
  if (rows == null) rows = res;
  if (rows == null) return [];
  if (!Array.isArray(rows)) {
    // 常见包装：{ list } / { records } / { data } / { rows }；PageResult { list, total }
    rows = rows.list || rows.records || rows.rows || rows.data || rows.options || null;
  }
  if (rows == null) return [];
  if (!Array.isArray(rows)) return [rows];
  return rows;
}

function mapRow(row, labelField, valueField, index) {
  if (row == null || typeof row !== 'object') {
    const text = row == null ? '' : String(row);
    return { label: text, value: text, raw: row };
  }
  const labelKey = labelField || LABEL_CANDIDATES.find((k) => row[k] !== undefined && row[k] !== null && row[k] !== '');
  const valueKey = valueField || VALUE_CANDIDATES.find((k) => row[k] !== undefined && row[k] !== null);
  const label = labelKey ? row[labelKey] : undefined;
  const value = valueKey ? row[valueKey] : undefined;
  return {
    label: label === undefined || label === null || label === '' ? String(value ?? `选项${index + 1}`) : String(label),
    value: value === undefined || value === null ? (label ?? index) : value,
    disabled: false,
    raw: row,
  };
}

async function fetchOptions(entry, dsCode, labelField, valueField, responsePath) {
  entry.loading = true;
  entry.error = '';
  try {
    // 携带运行时流程上下文（审批单=实例ID → 后端可解析流程发起人变量；发起单=空 → 发起人=当前登录用户）
    const res = await bpmDataSourceApi.execute(dsCode, {}, runtimeContext.processInstanceId || undefined);
    const rows = normalizeRows(res, responsePath);
    entry.list = rows.map((row, i) => mapRow(row, labelField, valueField, i));
    entry.fetchedAt = Date.now();
  } catch (e) {
    entry.list = [];
    entry.error = (e && e.message) || '数据源调用失败';
    entry.fetchedAt = Date.now();
    console.warn('[useOptionsSource] 动态选项加载失败:', dsCode, e);
  } finally {
    entry.loading = false;
    entry.promise = null;
  }
}

/**
 * 在 useProps 的 computed 中调用：保证数据源选项已发起加载，并返回响应式条目。
 * 返回 { list, loading, error }，list 为 [{label, value, disabled, raw}]。
 */
export function ensureDynamicOptions(node) {
  const options = node?.options || {};
  const dsCode = options.dsCode;
  if (!dsCode) {
    return { list: [], loading: false, error: '' };
  }
  const labelField = options.dsLabelField || '';
  const valueField = options.dsValueField || '';
  const responsePath = options.dsResponsePath || '';
  // 缓存键必须包含流程实例 ID：发起人相关的选项结果在不同实例/发起单之间不可复用
  const cacheKey = `${dsCode}|${responsePath}|${labelField}|${valueField}|${runtimeContext.processInstanceId || ''}`;
  let entry = store[cacheKey];
  if (!entry) {
    store[cacheKey] = { list: [], loading: false, error: '', fetchedAt: 0, promise: null };
    // 关键：取回 reactive 代理（而不是原始对象），后续变更才能触发依赖更新
    entry = store[cacheKey];
  }
  const ttl = entry.error ? ERROR_TTL_MS : CACHE_TTL_MS;
  const expired = !entry.fetchedAt || Date.now() - entry.fetchedAt > ttl;
  if (!entry.loading && expired) {
    if (!entry.promise) {
      entry.promise = fetchOptions(entry, dsCode, labelField, valueField, responsePath);
    }
  }
  return entry;
}

/** 设计器配置面板「测试取数」：绕过缓存强制拉取并返回映射结果 */
export async function testDynamicOptions(dsCode, labelField, valueField, responsePath) {
  const rows = normalizeRows(await bpmDataSourceApi.execute(dsCode, {}), responsePath);
  return rows.map((row, i) => mapRow(row, labelField, valueField, i));
}

/**
 * 引用端「列选择」：拉一次数据并返回候选列 [{ key, sample }]（key 为列名，sample 为首行示例值）。
 * 供表单设计器/流程设计器把「文案字段/取值字段」从手输升级为下拉选择。
 */
export async function fetchDsColumns(dsCode, responsePath) {
  const res = await bpmDataSourceApi.execute(dsCode, {});
  const rows = normalizeRows(res, responsePath);
  const first = rows.find((r) => r && typeof r === 'object');
  if (!first) return [];
  return Object.keys(first)
    .filter((k) => !k.startsWith('__'))
    .map((k) => {
      const sample = first[k];
      return {
        key: k,
        sample: sample === null || sample === undefined ? '' : String(sample),
      };
    });
}

/** 表单结构序列化前清理（raw 引用不入库）——暂由使用方按需处理 */
export function pickRuntimeOptions(entry) {
  return (entry?.list || []).map(({ label, value, disabled }) => ({ label, value, disabled }));
}
