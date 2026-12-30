<script>
  export default {
    name: 'ErApprovalOpinion',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import PcView from './pc.vue';
  const props = defineProps(['data', 'params']);
</script>
<template>
  <PcView :data="data" :params="params" />
</template>
