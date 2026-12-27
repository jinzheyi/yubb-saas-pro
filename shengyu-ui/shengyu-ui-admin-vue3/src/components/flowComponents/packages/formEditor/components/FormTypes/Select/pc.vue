<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'er-select',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { computed } from 'vue';
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelect_pc');
  // Element Plus 2.11+ el-select 原生支持 options prop，与子级 <el-option> 共存会重复渲染；剔除非透传字段避免冲突
  const selectAttrs = computed(() => {
    const { options, optionsLoading, optionsError, ...rest } = props.params || {};
    return rest;
  });
</script>
<template>
  <el-select :class="[ns.b()]" style="width: 100%" v-model="data.options.defaultValue" v-bind="selectAttrs">
    <el-option v-for="item in params.options" :key="item.value" :label="item.label" :value="item.value" />
  </el-select>
</template>

<style scoped></style>
