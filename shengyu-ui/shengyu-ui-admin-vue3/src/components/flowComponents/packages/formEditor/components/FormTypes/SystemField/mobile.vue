<script>
  export default {
    name: 'ErSystemFieldMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import SystemFieldPc from './pc.vue';
  const props = defineProps(['data', 'params']);
</script>
<template>
  <SystemFieldPc :data="data" :params="params" />
</template>
