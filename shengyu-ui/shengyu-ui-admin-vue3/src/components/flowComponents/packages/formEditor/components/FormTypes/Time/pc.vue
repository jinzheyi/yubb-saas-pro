<script>
  import { computed, inject } from 'vue';
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'er-time',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesTime_pc');
  const ER = inject('Everright', null);
  const rowCtx = inject('subformRowContext', null);

  const cellState = computed(() => {
    const states = ER?.state?.subformCellStates;
    if (!states || !rowCtx) return null;
    const subKey = typeof rowCtx.subformKey === 'function' ? rowCtx.subformKey() : rowCtx.subformKey;
    const rIdx = typeof rowCtx.rowIndex === 'function' ? rowCtx.rowIndex() : rowCtx.rowIndex;
    const colKey = props.data?.key || props.data?.id;
    return states[`${subKey}:${rIdx}:${colKey}`] || null;
  });

  const renderMode = computed(() => cellState.value?.renderAs || 'time');
  const dynamicOptions = computed(() => cellState.value?.options || []);
  const mergedDisabled = computed(() => cellState.value?.disabled ?? props.params?.disabled);
  const timeValueRegex = /^\d{1,2}:\d{2}(:\d{2})?$/;
  const safeTimeModel = computed({
    get: () => {
      const val = props.data?.options?.defaultValue;
      if (val instanceof Date) return val;
      if (typeof val === 'string' && timeValueRegex.test(val.trim())) return val;
      return '';
    },
    set: (val) => {
      if (props.data?.options) {
        props.data.options.defaultValue = val ?? '';
      }
    },
  });
</script>
<template>
  <span v-if="renderMode === 'hidden'" class="inline-block w-full text-center text-slate-400">-</span>
  <el-select
    v-else-if="renderMode === 'select'"
    v-model="data.options.defaultValue"
    :disabled="mergedDisabled"
    :placeholder="cellState?.placeholder || '请选择'"
    clearable
    style="width: 100%"
  >
    <el-option
      v-for="opt in dynamicOptions"
      :key="opt.value"
      :label="opt.label"
      :value="opt.value"
    />
  </el-select>
  <el-time-picker
    v-else
    :class="[ns.b()]"
    v-model="safeTimeModel"
    v-bind="params"
    :disabled="mergedDisabled"
    :format="data?.options?.format || 'HH:mm:ss'"
    :value-format="data?.options?.valueFormat || data?.options?.format || 'HH:mm:ss'"
  />
</template>

<style scoped></style>
