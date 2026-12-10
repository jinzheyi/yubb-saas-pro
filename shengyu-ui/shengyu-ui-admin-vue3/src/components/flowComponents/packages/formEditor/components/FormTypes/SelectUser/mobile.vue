<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'ErSelectUser',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelectUser_mobile');
  import SelectUser from '@/components/flowComponents/SelectUser.vue';
</script>
<template>
  <SelectUser v-model="data.options.defaultValue" :class="[ns.b()]" v-bind="params" />
</template>

<style scoped></style>
