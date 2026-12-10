<script>
  import hooks from '@/components/flowComponents/packages/hooks';
  export default {
    name: 'ErSelectUser',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  // import { watch } from 'vue'
  import SelectUser from '@/components/flowComponents/SelectUser.vue';
  const props = defineProps(['data', 'params']);
  const ns = hooks.useNamespace('FormTypesSelectUser_pc');

  /*watch(
	() => props.params,
	v => {
		console.error(v, 'SelectUser params')
	}
)*/
</script>
<template>
  <SelectUser v-model="data.options.defaultValue" :class="[ns.b()]" v-bind="params" />
</template>

<style scoped></style>
