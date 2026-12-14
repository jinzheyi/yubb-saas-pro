<script>
  export default {
    name: 'ErSerialNoMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import SerialNoPc from './pc.vue';
  const props = defineProps(['data', 'params']);
</script>
<template>
  <SerialNoPc :data="data" :params="params" />
</template>
