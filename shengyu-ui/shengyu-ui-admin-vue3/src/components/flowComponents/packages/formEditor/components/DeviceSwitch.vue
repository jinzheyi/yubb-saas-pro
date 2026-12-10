<script>
  import { ref, inject } from 'vue';
  import hooks from '@/components/flowComponents/packages/hooks';
  import Icon from '@/components/flowComponents/packages/icon';
  export default {
    name: 'er-DeviceSwitch',
  };
</script>
<script setup>
  const props = defineProps({
    modelValue: {
      type: String,
      default: 'pc',
    },
  });
  const emit = defineEmits(['update:modelValue']);
  // const ER = inject('Everright')
  const ns = hooks.useNamespace('DeviceSwitch');
  // const {
  //   state
  // } = hooks.useTarget()
  // const element = ref('')
  // defineExpose({
  //   $el: element
  // })
</script>
<template>
  <div :class="[ns.b()]">
    <Icon @click="() => emit('update:modelValue', 'pc')" icon="PC" :class="[ns.e('icon'), props.modelValue === 'pc' && 'active']"/>
    <Icon @click="() => emit('update:modelValue', 'mobile')" icon="cellphone" :class="[ns.e('icon'), props.modelValue === 'mobile' && 'active']"/>
    <!--    <Icon @click="() => ER.switchPlatform('pc')" icon="PC" :class="[ns.e('icon'), state.platform === 'pc' && 'active']"></Icon>-->
    <!--    <Icon @click="() => ER.switchPlatform('mobile')" icon="cellphone" :class="[ns.e('icon'), state.platform === 'mobile' && 'active']"></Icon>-->
  </div>
</template>

<style scoped></style>
