<script>
  export default {
    name: 'ErFormula',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, watch, computed } from 'vue';
  import dayjs from 'dayjs';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  const toDayjs = (val) => {
    if (val === undefined || val === null || val === '') return null;
    if (typeof val === 'number' || /^\d{9,13}$/.test(String(val).trim())) {
      const n = Number(val);
      return n < 1e12 ? dayjs.unix(n) : dayjs(n);
    }
    const d = dayjs(val);
    return d.isValid() ? d : null;
  };

  const calcDateDiff = (argsStr, valuesMap, unit) => {
    const tokens = argsStr.split(',').map((s) => s.trim()).filter(Boolean);
    const resolveRaw = (token) => {
      const m = token.match(/^\{([^}]+)\}$/);
      return m ? valuesMap[m[1].trim()] : valuesMap[token];
    };
    let startVal;
    let endVal;
    if (tokens.length === 1) {
      const arr = resolveRaw(tokens[0]);
      if (Array.isArray(arr) && arr.length >= 2) {
        [startVal, endVal] = arr;
      }
    } else if (tokens.length >= 2) {
      startVal = resolveRaw(tokens[0]);
      endVal = resolveRaw(tokens[1]);
    }
    const s = toDayjs(startVal);
    const e = toDayjs(endVal);
    if (!s || !e) return '0';
    const diffHours = e.diff(s, 'minute') / 60;
    const result = unit === 'day' ? diffHours / 24 : diffHours;
    return String(Math.max(0, result));
  };

  const collectFieldValues = () => {
    const map = {};
    const fields = ER?.state?.fields || [];
    for (const f of fields) {
      if (f.id) map[f.id] = f.options?.defaultValue;
      if (f.key) map[f.key] = f.options?.defaultValue;
      if (f.label) map[f.label] = f.options?.defaultValue;
    }
    return map;
  };

  const evaluateFormula = (expr, valuesMap) => {
    if (!expr || typeof expr !== 'string') return '';
    try {
      // 支持 DAYS({日期区间}) / DAYS({开始},{结束}) 与 HOURS(...)
      let normalized = expr.replace(/(DAYS|HOURS)\(([^)]+)\)/gi, (_, fn, args) =>
        calcDateDiff(args, valuesMap, fn.toUpperCase() === 'DAYS' ? 'day' : 'hour')
      );
      // 支持 SUM(subformKey.fieldKey) 汇总
      normalized = normalized.replace(/SUM\(([^)]+)\)/gi, (_, path) => {
        const [subKey, colKey] = path.split('.').map((s) => s.trim());
        const subRows = valuesMap[subKey];
        if (!Array.isArray(subRows)) return '0';
        const sum = subRows.reduce((acc, row) => acc + (Number(row?.[colKey]) || 0), 0);
        return String(sum);
      });
      // 支持 {字段名或key} 替换
      normalized = normalized.replace(/\{([^}]+)\}/g, (_, k) => {
        const val = valuesMap[k.trim()];
        const num = Number(val);
        return Number.isFinite(num) ? String(num) : '0';
      });
      // 仅允许安全数学字符计算
      if (!/^[0-9+\-*/().\s]+$/.test(normalized)) {
        return '';
      }
      const result = Function(`"use strict"; return (${normalized});`)();
      if (!Number.isFinite(result)) return '';
      const precision = Number(props.data?.options?.precision ?? 2);
      return Number(result.toFixed(precision));
    } catch {
      return '';
    }
  };

  watch(
    () => (ER?.state?.fields || []).map((f) => f.options?.defaultValue),
    () => {
      const expr = props.data?.options?.expression;
      if (!expr) return;
      const val = evaluateFormula(expr, collectFieldValues());
      if (val !== '' && props.data.options.defaultValue !== val) {
        props.data.options.defaultValue = val;
      }
    },
    { deep: true, immediate: true }
  );

  const displayText = computed(() => {
    const v = props.data?.options?.defaultValue;
    if (v === undefined || v === null || v === '') return '';
    const unit = props.data?.options?.unit ? ` ${props.data.options.unit}` : '';
    return `${v}${unit}`;
  });
</script>
<template>
  <el-input
    :model-value="displayText"
    readonly
    :placeholder="params?.placeholder || '自动计算'"
  />
</template>
