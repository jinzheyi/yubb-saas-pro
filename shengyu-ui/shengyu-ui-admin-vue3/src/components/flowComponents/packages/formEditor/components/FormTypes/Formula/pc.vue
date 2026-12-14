<script>
  export default {
    name: 'ErFormula',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, watch, computed } from 'vue';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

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
      // 支持 SUM(subformKey.fieldKey) 汇总
      let normalized = expr.replace(/SUM\(([^)]+)\)/gi, (_, path) => {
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
