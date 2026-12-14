<script>
  export default {
    name: 'ErFormulaMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import FormulaPc from './pc.vue';
  const props = defineProps(['data', 'params']);
</script>
<template>
  <FormulaPc :data="data" :params="params" />
</template>
