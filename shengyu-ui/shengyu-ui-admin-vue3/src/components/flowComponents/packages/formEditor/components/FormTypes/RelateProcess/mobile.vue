<script>
  export default {
    name: 'ErRelateProcessMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { computed } from 'vue';
  const props = defineProps(['data', 'params']);
  const selectedItems = computed(() => (Array.isArray(props.data?.options?.defaultValue) ? props.data.options.defaultValue : []));
</script>
<template>
  <div class="flex flex-wrap gap-1">
    <van-tag v-for="item in selectedItems" :key="item.instanceId" type="primary" plain>
      {{ item.processName }}
    </van-tag>
    <span v-if="!selectedItems.length" class="text-xs text-slate-400">{{ $t('bpm.k1201') }}</span>
  </div>
</template>
