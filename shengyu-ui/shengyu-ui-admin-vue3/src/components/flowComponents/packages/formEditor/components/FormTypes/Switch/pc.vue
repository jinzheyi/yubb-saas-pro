<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'er-switch',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
</script>
<template>
  <el-switch v-model="data.options.defaultValue" v-bind="params" />
</template>

<style scoped></style>
