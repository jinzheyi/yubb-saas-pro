<script>
  export default {
    name: 'ErMoneyCapitalMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import MoneyCapitalPc from './pc.vue';
  const props = defineProps(['data', 'params']);
</script>
<template>
  <MoneyCapitalPc :data="data" :params="params" />
</template>
