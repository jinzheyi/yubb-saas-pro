import { getCurrentScope, nextTick, onScopeDispose, watch } from 'vue';
import dayjs from 'dayjs';
import { ElMessage } from 'element-plus';
import bpmDataSourceApi from '@/api/bpm/datasource';
import { getDataSourceRuntimeContext } from '@/components/flowComponents/packages/hooks/use-options-source';
import { useUserStoreWithOut } from '@/store/modules/user';
import utils from '@/components/flowComponents/packages/utils';
import { bt } from '@/utils/bpmI18n'

const getFieldKey = (f: any) => f?.key || f?.id;

const findField = (state: any, key: string) =>
  (state.fields || []).find((f: any) => f.key === key || f.id === key);

const buildSafeContext = (state: any) => {
  const userStore = useUserStoreWithOut();
  const u = userStore.getUser || {};

  const getValue = (key: string) => {
    const f = findField(state, key);
    if (!f) return undefined;
    return f.type === 'subform' ? utils.getSubFormValues(f) : f.options?.defaultValue;
  };

  const setValue = (key: string, val: any) => {
    const f = findField(state, key);
    if (f?.options) {
      f.options.defaultValue = val;
    }
  };

  const setFieldState = (key: string, patch: { visible?: boolean; required?: boolean; readOnly?: boolean; disabled?: boolean; options?: any[] }) => {
    const f = findField(state, key);
    if (!f) return;
    if (!state.fieldsLogicState) state.fieldsLogicState = new Map();
    const prev = state.fieldsLogicState.get(f) || {};
    if (patch.visible !== undefined) prev.visible = patch.visible ? 1 : 0;
    if (patch.required !== undefined) prev.required = patch.required ? 1 : 0;
    if (patch.readOnly !== undefined) prev.readOnly = patch.readOnly ? 1 : 0;
    state.fieldsLogicState.set(f, prev);
    if (patch.disabled !== undefined && f.options) f.options.disabled = patch.disabled;
    if (Array.isArray(patch.options) && f.options) {
      f.options.data = patch.options;
      f.options.options = patch.options;
      if (f.options.dataKey) {
        if (!state.data) state.data = {};
        if (!state.data[f.options.dataKey]) {
          state.data[f.options.dataKey] = { type: f.type, list: patch.options };
        } else {
          state.data[f.options.dataKey].list = patch.options;
        }
      }
    }
  };

  const getSubformRows = (subformKey: string) => {
    const f = findField(state, subformKey);
    if (!f || f.type !== 'subform') return [];
    return utils.getSubFormValues(f) || [];
  };

  const getRowValue = (subformKey: string, rowIndex: number, colKey: string) => {
    const f = findField(state, subformKey);
    if (!f || f.type !== 'subform' || !Array.isArray(f.list) || !f.list[rowIndex]) return undefined;
    let found: any = undefined;
    f.list[rowIndex].forEach((block: any) => {
      const targets = Array.isArray(block?.columns) ? block.columns : [block];
      targets.forEach((cell: any) => {
        if (cell && (cell.key === colKey || cell.id === colKey)) {
          found = cell.options?.defaultValue;
        }
      });
    });
    return found;
  };

  const setRowValue = (subformKey: string, rowIndex: number, colKey: string, val: any) => {
    const f = findField(state, subformKey);
    if (!f || f.type !== 'subform' || !Array.isArray(f.list) || !f.list[rowIndex]) return;
    f.list[rowIndex].forEach((block: any) => {
      const targets = Array.isArray(block?.columns) ? block.columns : [block];
      targets.forEach((cell: any) => {
        if (cell && (cell.key === colKey || cell.id === colKey) && cell.options) {
          cell.options.defaultValue = val;
        }
      });
    });
  };

  const setRowCellState = (
    subformKey: string,
    rowIndex: number,
    colKey: string,
    patch: { disabled?: boolean; required?: boolean; renderAs?: string; options?: any[]; placeholder?: string }
  ) => {
    if (!state.subformCellStates) state.subformCellStates = {};
    const k = `${subformKey}:${rowIndex}:${colKey}`;
    state.subformCellStates[k] = { ...(state.subformCellStates[k] || {}), ...patch };
    const f = findField(state, subformKey);
    if (f && Array.isArray(f.list) && f.list[rowIndex]) {
      f.list[rowIndex].forEach((block: any) => {
        const targets = Array.isArray(block?.columns) ? block.columns : [block];
        targets.forEach((cell: any) => {
          if (cell && (cell.key === colKey || cell.id === colKey) && cell.options) {
            if (patch.disabled !== undefined) cell.options.disabled = patch.disabled;
            if (patch.required !== undefined) cell.options.required = patch.required;
            if (patch.placeholder !== undefined) cell.options.placeholder = patch.placeholder;
          }
        });
      });
    }
  };

  const callDataSource = async (dsCode: string, params: Record<string, any> = {}) => {
    // 透传运行时流程上下文（审批单填写/查看时宿主已注入 processInstanceId），
    // 供后端解析 ${sys.startUserId} / ${sys.startUserNickname} / ${sys.processInstanceId}
    const runtime = getDataSourceRuntimeContext();
    return await bpmDataSourceApi.execute(dsCode, params, runtime.processInstanceId || undefined);
  };

  const isAllReadOnly = () => {
    const fields = Array.isArray(state.fields) ? state.fields : [];
    const interactive = fields.filter((f: any) => f && !['staticText', 'divider', 'html', 'approvalOpinion', 'systemField', 'serialNo'].includes(f.type));
    return interactive.length > 0 && interactive.every((f: any) => f.options?.disabled === true);
  };

  let lastMsgKey = '';
  let lastMsgAt = 0;
  const safeNotify = (level: 'info' | 'warning' | 'success' | 'error', msg: any) => {
    if (isAllReadOnly()) return;
    const text = typeof msg === 'string' ? msg : msg?.message || String(msg || '');
    if (!text.trim()) return;
    const key = `${level}:${text}`;
    const now = Date.now();
    if (key === lastMsgKey && now - lastMsgAt < 1500) return;
    lastMsgKey = key;
    lastMsgAt = now;
    (ElMessage[level] || ElMessage.info)({
      message: String(text),
      dangerouslyUseHTMLString: false,
    });
  };

  return {
    getValue,
    setValue,
    setFieldState,
    getSubformRows,
    getRowValue,
    setRowValue,
    setRowCellState,
    callDataSource,
    user: { id: u.id, nickname: u.nickname, deptId: u.deptId },
    message: {
      info: (m: any) => safeNotify('info', m),
      warning: (m: any) => safeNotify('warning', m),
      success: (m: any) => safeNotify('success', m),
      error: (m: any) => safeNotify('error', m),
    },
    dayjs,
  };
};

const resolveParams = (mapping: Record<string, any> = {}, ctx: any) => {
  const resolved: Record<string, any> = {};
  for (const [k, raw] of Object.entries(mapping)) {
    if (typeof raw === 'string') {
      const formMatch = raw.match(/^\$\{form\.([^}]+)\}$/);
      if (formMatch) {
        resolved[k] = ctx.getValue(formMatch[1].trim());
        continue;
      }
      if (raw === '${user.id}') {
        resolved[k] = ctx.user.id;
        continue;
      }
      if (raw === '${user.nickname}') {
        resolved[k] = ctx.user.nickname;
        continue;
      }
    }
    resolved[k] = raw;
  }
  return resolved;
};

const applyResultMapping = (data: any, resultMapping: Record<string, string> = {}, ctx: any) => {
  if (!data || typeof data !== 'object') return;
  const row = Array.isArray(data) ? data[0] : data;
  if (!row || typeof row !== 'object') return;
  for (const [resKey, targetFieldKey] of Object.entries(resultMapping)) {
    if (resKey in row && targetFieldKey) {
      ctx.setValue(targetFieldKey, row[resKey]);
    }
  }
};

// 脚本扩展（管理员）的受限全局对象：屏蔽浏览器宿主能力，降低误用/注入风险
// 真沙箱：在独立 Web Worker 中执行脚本（无 DOM / 无 localStorage / 无 fetch），
// 仅通过受限 ctx 代理与主线程交互（读值、写值、字段状态、数据源、提示）。
// Worker 不可用时降级为主线程作用域遮蔽执行。
const SANDBOX_SHADOW_NAMES = [
  'window', 'document', 'self', 'top', 'parent', 'globalThis', 'frames', 'opener',
  'fetch', 'XMLHttpRequest', 'WebSocket', 'EventSource', 'Worker', 'SharedWorker', 'importScripts',
  'localStorage', 'sessionStorage', 'indexedDB', 'navigator', 'location', 'history',
  'open', 'alert', 'confirm', 'prompt', 'Function', 'postMessage', 'close'
];
const SANDBOX_SHADOW_CODE = SANDBOX_SHADOW_NAMES.map((name) => `const ${name} = undefined;`).join('\n');
const SANDBOX_TIMEOUT_MS = 5000;

// Worker 内部源码：不依赖任何外部模块，内置最小 dayjs 兼容实现与受限 ctx 代理
const SANDBOX_WORKER_SOURCE = `
var FORBIDDEN_NAMES = ${JSON.stringify(SANDBOX_SHADOW_NAMES)};
// 先屏蔽 Worker 自身全局能力，避免脚本通过 constructor 等方式逃逸后继续调用
['fetch', 'XMLHttpRequest', 'WebSocket', 'EventSource', 'importScripts', 'indexedDB', 'caches', 'BroadcastChannel'].forEach(function (k) {
  try { self[k] = undefined; } catch (e) {}
});
var __blocked = function (name) {
  return new Proxy(function () {}, {
    get: function () { throw new Error('脚本禁止访问受限全局对象：' + name); },
    set: function () { throw new Error('脚本禁止修改受限全局对象：' + name); },
    apply: function () { throw new Error('脚本禁止调用受限全局对象：' + name); },
    construct: function () { throw new Error('脚本禁止构造受限全局对象：' + name); }
  });
};
var SHADOW_CODE = FORBIDDEN_NAMES.map(function (n) { return 'const ' + n + ' = __blocked(' + JSON.stringify(n) + ');'; }).join('\\n');
var __pad = function (n, len) { return String(n).padStart(len || 2, '0'); };
var __toDate = function (v) {
  if (v && typeof v === 'object' && v.__isDayjs) return new Date(v.valueOf());
  if (v === undefined || v === null) return new Date();
  return new Date(v);
};
var __unit = function (u) {
  var m = { y: 'year', year: 'year', years: 'year', M: 'month', month: 'month', months: 'month', d: 'day', day: 'day', days: 'day', h: 'hour', hour: 'hour', hours: 'hour', m: 'minute', minute: 'minute', minutes: 'minute', s: 'second', second: 'second', seconds: 'second' };
  return m[u] || u;
};
var __dayjs = function (input) {
  var d = __toDate(input);
  var api = {
    __isDayjs: true,
    valueOf: function () { return d.getTime(); },
    unix: function () { return Math.floor(d.getTime() / 1000); },
    toDate: function () { return new Date(d.getTime()); },
    toISOString: function () { return d.toISOString(); },
    format: function (fmt) {
      var map = { YYYY: d.getFullYear(), MM: __pad(d.getMonth() + 1), DD: __pad(d.getDate()), HH: __pad(d.getHours()), mm: __pad(d.getMinutes()), ss: __pad(d.getSeconds()), SSS: __pad(d.getMilliseconds(), 3) };
      return (fmt || 'YYYY-MM-DD HH:mm:ss').replace(/YYYY|MM|DD|HH|mm|ss|SSS/g, function (k) { return String(map[k]); });
    },
    add: function (n, unit) {
      var nd = new Date(d.getTime()); var u = __unit(unit);
      if (u === 'year') nd.setFullYear(nd.getFullYear() + n);
      else if (u === 'month') nd.setMonth(nd.getMonth() + n);
      else if (u === 'day') nd.setDate(nd.getDate() + n);
      else if (u === 'hour') nd.setHours(nd.getHours() + n);
      else if (u === 'minute') nd.setMinutes(nd.getMinutes() + n);
      else if (u === 'second') nd.setSeconds(nd.getSeconds() + n);
      return __dayjs(nd);
    },
    subtract: function (n, unit) { return api.add(-n, unit); },
    startOf: function (unit) {
      var nd = new Date(d.getTime()); var u = __unit(unit);
      if (u === 'year') { nd.setMonth(0); nd.setDate(1); nd.setHours(0, 0, 0, 0); }
      else if (u === 'month') { nd.setDate(1); nd.setHours(0, 0, 0, 0); }
      else if (u === 'day') { nd.setHours(0, 0, 0, 0); }
      else if (u === 'hour') { nd.setMinutes(0, 0, 0); }
      else if (u === 'minute') { nd.setSeconds(0, 0); }
      nd.setMilliseconds(0);
      return __dayjs(nd);
    },
    endOf: function (unit) {
      var nd = new Date(d.getTime()); var u = __unit(unit);
      if (u === 'year') { nd.setMonth(11); nd.setDate(31); nd.setHours(23, 59, 59, 999); }
      else if (u === 'month') { nd.setMonth(nd.getMonth() + 1); nd.setDate(0); nd.setHours(23, 59, 59, 999); }
      else if (u === 'day') { nd.setHours(23, 59, 59, 999); }
      else if (u === 'hour') { nd.setMinutes(59, 59, 999); }
      else if (u === 'minute') { nd.setSeconds(59, 999); }
      nd.setMilliseconds(999);
      return __dayjs(nd);
    },
    diff: function (other, unit) {
      var ms = d.getTime() - __toDate(other).getTime(); var u = __unit(unit);
      if (u === 'year') return Math.floor(ms / 31536000000);
      if (u === 'month') return Math.floor(ms / 2592000000);
      if (u === 'day') return Math.floor(ms / 86400000);
      if (u === 'hour') return Math.floor(ms / 3600000);
      if (u === 'minute') return Math.floor(ms / 60000);
      if (u === 'second') return Math.floor(ms / 1000);
      return ms;
    },
    isBefore: function (o) { return d.getTime() < __toDate(o).getTime(); },
    isAfter: function (o) { return d.getTime() > __toDate(o).getTime(); },
    isSame: function (o) { return d.getTime() === __toDate(o).getTime(); },
    year: function () { return d.getFullYear(); },
    month: function () { return d.getMonth(); },
    date: function () { return d.getDate(); },
    hour: function () { return d.getHours(); },
    minute: function () { return d.getMinutes(); },
    second: function () { return d.getSeconds(); },
    day: function () { return d.getDay(); }
  };
  return api;
};

var pendingRpc = {};
var rpcSeq = 0;
var rpc = function (method, args) {
  return new Promise(function (resolve, reject) {
    var callId = ++rpcSeq;
    pendingRpc[callId] = { resolve: resolve, reject: reject };
    self.postMessage({ type: 'rpc', callId: callId, method: method, args: args });
  });
};

var createCtx = function (spec, ops) {
  var values = Object.assign({}, (spec && spec.values) || {});
  var pushMessage = function (type, args) {
    ops.push({ op: 'message', type: type, args: Array.prototype.slice.call(args) });
  };
  var messageFn = function () { pushMessage('info', arguments); };
  messageFn.success = function () { pushMessage('success', arguments); };
  messageFn.warning = function () { pushMessage('warning', arguments); };
  messageFn.error = function () { pushMessage('error', arguments); };
  messageFn.info = function () { pushMessage('info', arguments); };
  return {
    getValue: function (key) { return values[key]; },
    setValue: function (key, val) {
      values[key] = val;
      ops.push({ op: 'setValue', key: key, value: val });
    },
    setFieldState: function (key, patch) {
      ops.push({ op: 'setFieldState', key: key, patch: patch || {} });
    },
    getSubformRows: function (subformKey) {
      var rows = values[subformKey];
      return Array.isArray(rows) ? rows : [];
    },
    getRowValue: function (subformKey, rowIndex, colKey) {
      var rows = values[subformKey];
      if (!Array.isArray(rows) || !rows[rowIndex]) return undefined;
      return rows[rowIndex][colKey];
    },
    setRowValue: function (subformKey, rowIndex, colKey, val) {
      if (!Array.isArray(values[subformKey])) values[subformKey] = [];
      if (!values[subformKey][rowIndex]) values[subformKey][rowIndex] = {};
      values[subformKey][rowIndex][colKey] = val;
      ops.push({ op: 'setRowValue', subformKey: subformKey, rowIndex: rowIndex, colKey: colKey, value: val });
    },
    setRowCellState: function (subformKey, rowIndex, colKey, patch) {
      ops.push({ op: 'setRowCellState', subformKey: subformKey, rowIndex: rowIndex, colKey: colKey, patch: patch || {} });
    },
    callDataSource: function (dsCode, params) {
      return rpc('callDataSource', [dsCode, params || {}]);
    },
    user: (spec && spec.user) || {},
    message: messageFn,
    dayjs: __dayjs
  };
};

self.onmessage = async function (ev) {
  var msg = ev.data || {};
  if (msg.type === 'rpcResult') {
    var p = pendingRpc[msg.callId];
    if (p) {
      delete pendingRpc[msg.callId];
      if (msg.ok) p.resolve(msg.value);
      else p.reject(new Error(msg.error || '数据源调用失败'));
    }
    return;
  }
  if (msg.type !== 'run') return;
  var ops = [];
  try {
    var args = (msg.args || []).map(function (a) {
      if (a && a.__sandboxCtx__) return createCtx(a.spec || {}, ops);
      return a;
    });
    var AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
    var body = '"use strict";\\n' + SHADOW_CODE + '\\n' + msg.code;
    var fn = AsyncFunction.apply(null, (msg.argNames || []).concat([body]));
    var result = await fn.apply(null, args);
    self.postMessage({ type: 'done', id: msg.id, result: result, ops: ops });
  } catch (err) {
    self.postMessage({ type: 'error', id: msg.id, message: (err && err.message) || String(err), ops: ops });
  }
};
`;

let sandboxWorkerUrl: string | null = null;
const getSandboxWorkerUrl = () => {
  if (!sandboxWorkerUrl) {
    const blob = new Blob([SANDBOX_WORKER_SOURCE], { type: 'application/javascript' });
    sandboxWorkerUrl = URL.createObjectURL(blob);
  }
  return sandboxWorkerUrl;
};

const toPlain = (val: any) => {
  if (val === undefined) return undefined;
  try {
    return JSON.parse(JSON.stringify(val));
  } catch {
    return val;
  }
};

const buildCtxSnapshot = (state: any) => {
  const userStore = useUserStoreWithOut();
  const u = userStore.getUser || {};
  const values: Record<string, any> = {};
  (state.fields || []).forEach((f: any) => {
    const rawVal = f.type === 'subform' ? utils.getSubFormValues(f) : f?.options?.defaultValue;
    const val = toPlain(rawVal);
    if (f?.key !== undefined && f?.key !== null) {
      values[f.key] = val;
    }
    if (f?.id !== undefined && f?.id !== null && values[f.id] === undefined) {
      values[f.id] = val;
    }
  });
  return { values, user: { id: u.id, nickname: u.nickname, deptId: u.deptId } };
};

const applySandboxOps = (ops: any[], ctx: any) => {
  (ops || []).forEach((op: any) => {
    try {
      if (op.op === 'setValue') {
        ctx.setValue(op.key, op.value);
      } else if (op.op === 'setFieldState') {
        ctx.setFieldState(op.key, op.patch || {});
      } else if (op.op === 'setRowValue') {
        ctx.setRowValue(op.subformKey, op.rowIndex, op.colKey, op.value);
      } else if (op.op === 'setRowCellState') {
        ctx.setRowCellState(op.subformKey, op.rowIndex, op.colKey, op.patch || {});
      } else if (op.op === 'message') {
        const method = ['info', 'warning', 'success', 'error'].includes(op.type) ? op.type : 'info';
        const fn = (ElMessage as any)[method] || ElMessage.info;
        const firstArg = Array.isArray(op.args) && op.args.length > 0 ? op.args[0] : '';
        const text = typeof firstArg === 'string'
          ? firstArg
          : (firstArg && typeof firstArg === 'object' ? String(firstArg.message ?? '') : String(firstArg ?? ''));
        if (typeof fn === 'function' && text.trim()) {
          // 强制禁用 dangerouslyUseHTMLString，防止 Web Worker 沙箱逃逸引发主线程 Stored XSS
          fn({ message: text, dangerouslyUseHTMLString: false });
        }
      }
    } catch (e) {
      console.warn('[useFormEnhance] 应用脚本结果失败:', e);
    }
  });
};

const runInSandboxWorker = (
  code: string,
  argNames: string[],
  args: any[],
  state: any,
  ctx: any
): Promise<any> => {
  return new Promise((resolve, reject) => {
    let worker: Worker;
    try {
      worker = new Worker(getSandboxWorkerUrl());
    } catch (e: any) {
      reject(new Error('脚本沙箱启动失败（可能被 CSP 拦截）：' + (e?.message || e)));
      return;
    }
    let settled = false;
    const finish = (fn: () => void) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      try {
        worker.terminate();
      } catch (e) {
        // ignore
      }
      fn();
    };
    const timer = setTimeout(
      () => finish(() => reject(new Error('脚本执行超时（超过 ' + SANDBOX_TIMEOUT_MS / 1000 + ' 秒），已中止执行'))),
      SANDBOX_TIMEOUT_MS
    );
    worker.onmessage = (ev: MessageEvent) => {
      const msg = ev.data || {};
      if (msg.type === 'rpc' && msg.method === 'callDataSource') {
        const [dsCode, params] = msg.args || [];
        // 与主线程 callDataSource 一致：透传运行时流程上下文
        const runtime = getDataSourceRuntimeContext();
        Promise.resolve(bpmDataSourceApi.execute(dsCode, params || {}, runtime.processInstanceId || undefined))
          .then((value) => worker.postMessage({ type: 'rpcResult', callId: msg.callId, ok: true, value }))
          .catch((err) =>
            worker.postMessage({
              type: 'rpcResult',
              callId: msg.callId,
              ok: false,
              error: (err && err.message) || String(err)
            })
          );
        return;
      }
      if (msg.type === 'done') {
        applySandboxOps(msg.ops, ctx);
        finish(() => resolve(msg.result));
      } else if (msg.type === 'error') {
        applySandboxOps((msg.ops || []).filter((o: any) => o.op === 'message'), ctx);
        finish(() => reject(new Error(msg.message || '脚本执行失败')));
      }
    };
    worker.onerror = (e: ErrorEvent) => {
      finish(() => reject(new Error(e?.message || '脚本沙箱执行异常')));
    };
    const payloadArgs = args.map((a) =>
      a === ctx ? { __sandboxCtx__: true, spec: buildCtxSnapshot(state) } : toPlain(a)
    );
    try {
      worker.postMessage({ type: 'run', id: 'run_' + Date.now(), code, argNames, args: payloadArgs });
    } catch (e: any) {
      finish(() => reject(new Error('脚本参数无法序列化到沙箱：' + (e?.message || e))));
    }
  });
};

const runSandboxedScript = async (code: string, argNames: string[], args: any[], state?: any, ctx?: any) => {
  if (!code || !code.trim()) return undefined;
  if (typeof Worker !== 'undefined' && state && ctx) {
    try {
      return await runInSandboxWorker(code, argNames, args, state, ctx);
    } catch (e: any) {
      throw new Error('脚本执行失败：' + (e?.message || e));
    }
  }
  // 降级：无 Worker 环境（如 SSR/单测）在主线程作用域遮蔽执行
  const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
  const fn = new AsyncFunction(...argNames, `"use strict";\n${SANDBOX_SHADOW_CODE}\n${code}`);
  return await fn(...args);
};

export const useFormEnhance = (state: any) => {
  let debounceTimers: Record<string, any> = {};
  // 保存本次注册的 watch 停止句柄，避免 setupEnhance 重复调用导致监听叠加
  let watchStops: Array<() => void> = [];

  const disposeEnhanceWatchers = () => {
    watchStops.forEach((stop) => {
      try {
        stop();
      } catch (e) {
        // ignore
      }
    });
    watchStops = [];
  };

  const execRule = async (rule: any, ctx: any) => {
    if (!rule?.dsCode) return;
    try {
      const params = resolveParams(rule.paramMapping || {}, ctx);
      // 透传运行时流程上下文，与选项数据源 / JS 沙箱 callDataSource 行为一致
      const runtime = getDataSourceRuntimeContext();
      const res = await bpmDataSourceApi.execute(rule.dsCode, params, runtime.processInstanceId || undefined);
      applyResultMapping(res, rule.resultMapping || {}, ctx);
    } catch (e) {
      console.warn('[useFormEnhance] 数据联动执行失败:', rule.dsCode, e);
    }
  };

  const setupEnhance = () => {
    disposeEnhanceWatchers();
    const ctx = buildSafeContext(state);
    const rules = Array.isArray(state.dataSources) ? state.dataSources : [];

    // setData 初始化回填阶段（含异步子表单挂载与默认值回写）禁止触发 onFieldChange 联动与提示弹窗
    let hydrating = true;
    nextTick(() => {
      setTimeout(() => {
        hydrating = false;
      }, 350);
    });

    const isReadOnlyForm = () => {
      const fields = Array.isArray(state.fields) ? state.fields : [];
      const interactive = fields.filter((f: any) => f && !['staticText', 'divider', 'html', 'approvalOpinion', 'systemField', 'serialNo'].includes(f.type));
      return interactive.length > 0 && interactive.every((f: any) => f.options?.disabled === true);
    };

    // 1. onLoad 数据源（仅在非全只读态触发）
    if (!isReadOnlyForm()) {
      rules.filter((r: any) => r.trigger === 'onLoad').forEach((r: any) => execRule(r, ctx));
    }

    // 2. onFieldChange 数据源
    rules
      .filter((r: any) => r.trigger === 'onFieldChange' && Array.isArray(r.watchFields) && r.watchFields.length)
      .forEach((rule: any) => {
        watchStops.push(
          watch(
            () => rule.watchFields.map((k: string) => ctx.getValue(k)),
            () => {
              if (hydrating || isReadOnlyForm()) return;
              clearTimeout(debounceTimers[rule.id]);
              debounceTimers[rule.id] = setTimeout(() => execRule(rule, ctx), 300);
            },
            { deep: true }
          )
        );
      });

    // 3. JS 增强生命周期
    const js = state.jsEnhance;
    if (js?.enabled) {
      if (js.onFormLoad && !isReadOnlyForm()) {
        runSandboxedScript(js.onFormLoad, ['ctx'], [ctx], state, ctx).catch((e) =>
          console.warn('[useFormEnhance] onFormLoad 脚本异常:', e)
        );
      }
      if (js.onFieldChange) {
        watchStops.push(
          watch(
            () => (state.fields || []).map((f: any) => f.options?.defaultValue),
            (newVals, oldVals) => {
              if (hydrating || !oldVals) return;
              (state.fields || []).forEach((f: any, idx: number) => {
                if (f.type !== 'subform' && !f.options?.disabled && newVals[idx] !== oldVals[idx]) {
                  runSandboxedScript(
                    js.onFieldChange,
                    ['fieldKey', 'newVal', 'oldVal', 'ctx'],
                    [getFieldKey(f), newVals[idx], oldVals[idx], ctx],
                    state,
                    ctx
                  ).catch((e) => console.warn('[useFormEnhance] onFieldChange 脚本异常:', e));
                }
              });
            },
            { deep: true }
          )
        );
        // 监听明细表行内任意列值变化（以 "subformKey.colKey" + rowIndex 触发 onFieldChange）
        watchStops.push(
          watch(
            () =>
              (state.fields || [])
                .filter((f: any) => f.type === 'subform')
                .map((sf: any) => ({
                  subKey: getFieldKey(sf),
                  disabled: Boolean(sf.options?.disabled),
                  rows: utils.getSubFormValues(sf),
                })),
            (newList, oldList) => {
              if (hydrating || !oldList) return;
              newList.forEach((item: any, sIdx: number) => {
                if (item.disabled) return;
                const prevItem = oldList[sIdx];
                if (!prevItem || !Array.isArray(item.rows)) return;
                item.rows.forEach((row: Record<string, any>, rowIndex: number) => {
                  const prevRow = prevItem.rows?.[rowIndex] || {};
                  Object.keys(row || {}).forEach((colKey) => {
                    if (row[colKey] !== prevRow[colKey]) {
                      runSandboxedScript(
                        js.onFieldChange,
                        ['fieldKey', 'newVal', 'oldVal', 'ctx', 'rowIndex'],
                        [`${item.subKey}.${colKey}`, row[colKey], prevRow[colKey], ctx, rowIndex],
                        state,
                        ctx
                      ).catch((e) => console.warn('[useFormEnhance] 明细行 onFieldChange 异常:', e));
                    }
                  });
                });
              });
            },
            { deep: true }
          )
        );
      }
    }
  };

  const rootWatchStop = watch(
    () => [state.dataSources, state.jsEnhance],
    () => {
      if ((state.dataSources && state.dataSources.length) || state.jsEnhance?.enabled) {
        setupEnhance();
      } else {
        disposeEnhanceWatchers();
      }
    },
    { deep: false }
  );

  if (getCurrentScope()) {
    onScopeDispose(() => {
      rootWatchStop();
      disposeEnhanceWatchers();
      Object.values(debounceTimers).forEach((t) => clearTimeout(t));
      debounceTimers = {};
    });
  }

  const runBeforeSubmit = async (): Promise<{ valid: boolean; message?: string }> => {
    const js = state.jsEnhance;
    if (!js?.enabled || !js.beforeSubmit?.trim()) {
      return { valid: true };
    }
    try {
      const ctx = buildSafeContext(state);
      const ret = await runSandboxedScript(js.beforeSubmit, ['ctx'], [ctx], state, ctx);
      if (ret === false) {
        return { valid: false, message: bt('bpm.k1100') };
      }
      if (ret && typeof ret === 'object' && ret.valid === false) {
        return { valid: false, message: ret.message || '自定义提交前校验未通过' };
      }
      return { valid: true };
    } catch (e: any) {
      return { valid: false, message: e?.message || '自定义提交前校验未通过' };
    }
  };

  return { runBeforeSubmit };
};
