<script>
  export default {
    name: 'ErSerialNo',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, onMounted } from 'vue';
  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);

  onMounted(() => {
    if (ER?.state?.mode === 'edit' || props.params?.disabled) return;
    if (props.data?.options?.defaultValue) return;
    const prefix = props.data?.options?.prefix || 'SP-';
    const digits = Math.max(2, Math.min(8, Number(props.data?.options?.digits || 4)));
    const d = new Date();
    const datePart = `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}${String(d.getDate()).padStart(2, '0')}`;
    const randPart = String(Math.floor(Math.random() * Math.pow(10, digits))).padStart(digits, '0');
    props.data.options.defaultValue = `${prefix}${datePart}-${randPart}`;
  });
</script>
<template>
  <el-input
    :model-value="data.options.defaultValue"
    readonly
    :placeholder="params?.placeholder || $t('bpm.k1087')"
  />
</template>
