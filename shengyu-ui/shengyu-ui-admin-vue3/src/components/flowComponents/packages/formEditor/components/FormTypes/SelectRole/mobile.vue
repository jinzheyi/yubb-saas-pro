<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'ErSelectRole',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelectRole_mobile');
  import SelectRole from '@/components/flowComponents/SelectRole.vue';
</script>
<template>
  <SelectRole v-model="data.options.defaultValue" :class="[ns.b()]" v-bind="params" />
</template>

<style scoped></style>
