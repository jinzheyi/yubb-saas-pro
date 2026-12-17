import { watch } from 'vue';
import dayjs from 'dayjs';
import { ElMessage } from 'element-plus';
import bpmDataSourceApi from '@/api/bpm/datasource';
import { useUserStoreWithOut } from '@/store/modules/user';

const getFieldKey = (f: any) => f?.key || f?.id;

const findField = (state: any, key: string) =>
  (state.fields || []).find((f: any) => f.key === key || f.id === key);

const buildSafeContext = (state: any) => {
  const userStore = useUserStoreWithOut();
  const u = userStore.getUser || {};

  const getValue = (key: string) => findField(state, key)?.options?.defaultValue;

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
    if (Array.isArray(patch.options) && f.options) f.options.data = patch.options;
  };

  const callDataSource = async (dsCode: string, params: Record<string, any> = {}) => {
    return await bpmDataSourceApi.execute(dsCode, params);
  };

  return {
    getValue,
    setValue,
    setFieldState,
    callDataSource,
    user: { id: u.id, nickname: u.nickname, deptId: u.deptId },
    message: ElMessage,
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

const runSandboxedScript = async (code: string, argNames: string[], args: any[]) => {
  if (!code || !code.trim()) return undefined;
  const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
  const fn = new AsyncFunction(...argNames, `"use strict";\n${code}`);
  return await fn(...args);
};

export const useFormEnhance = (state: any) => {
  let debounceTimers: Record<string, any> = {};

  const execRule = async (rule: any, ctx: any) => {
    if (!rule?.dsCode) return;
    try {
      const params = resolveParams(rule.paramMapping || {}, ctx);
      const res = await bpmDataSourceApi.execute(rule.dsCode, params);
      applyResultMapping(res, rule.resultMapping || {}, ctx);
    } catch (e) {
      console.warn('[useFormEnhance] 数据联动执行失败:', rule.dsCode, e);
    }
  };

  const setupEnhance = () => {
    const ctx = buildSafeContext(state);
    const rules = Array.isArray(state.dataSources) ? state.dataSources : [];

    // 1. onLoad 数据源
    rules.filter((r: any) => r.trigger === 'onLoad').forEach((r: any) => execRule(r, ctx));

    // 2. onFieldChange 数据源
    rules
      .filter((r: any) => r.trigger === 'onFieldChange' && Array.isArray(r.watchFields) && r.watchFields.length)
      .forEach((rule: any) => {
        watch(
          () => rule.watchFields.map((k: string) => ctx.getValue(k)),
          () => {
            clearTimeout(debounceTimers[rule.id]);
            debounceTimers[rule.id] = setTimeout(() => execRule(rule, ctx), 300);
          },
          { deep: true }
        );
      });

    // 3. JS 增强生命周期
    const js = state.jsEnhance;
    if (js?.enabled) {
      if (js.onFormLoad) {
        runSandboxedScript(js.onFormLoad, ['ctx'], [ctx]).catch((e) =>
          console.warn('[useFormEnhance] onFormLoad 脚本异常:', e)
        );
      }
      if (js.onFieldChange) {
        watch(
          () => (state.fields || []).map((f: any) => f.options?.defaultValue),
          (newVals, oldVals) => {
            if (!oldVals) return;
            (state.fields || []).forEach((f: any, idx: number) => {
              if (newVals[idx] !== oldVals[idx]) {
                runSandboxedScript(js.onFieldChange, ['fieldKey', 'newVal', 'oldVal', 'ctx'], [
                  getFieldKey(f),
                  newVals[idx],
                  oldVals[idx],
                  ctx,
                ]).catch((e) => console.warn('[useFormEnhance] onFieldChange 脚本异常:', e));
              }
            });
          },
          { deep: true }
        );
      }
    }
  };

  watch(
    () => [state.dataSources, state.jsEnhance],
    () => {
      if ((state.dataSources && state.dataSources.length) || state.jsEnhance?.enabled) {
        setupEnhance();
      }
    },
    { deep: false }
  );

  const runBeforeSubmit = async (): Promise<{ valid: boolean; message?: string }> => {
    const js = state.jsEnhance;
    if (!js?.enabled || !js.beforeSubmit?.trim()) {
      return { valid: true };
    }
    try {
      const ctx = buildSafeContext(state);
      const ret = await runSandboxedScript(js.beforeSubmit, ['ctx'], [ctx]);
      if (ret === false) {
        return { valid: false, message: '自定义提交前校验未通过' };
      }
      return { valid: true };
    } catch (e: any) {
      return { valid: false, message: e?.message || '自定义提交前校验未通过' };
    }
  };

  return { runBeforeSubmit };
};
