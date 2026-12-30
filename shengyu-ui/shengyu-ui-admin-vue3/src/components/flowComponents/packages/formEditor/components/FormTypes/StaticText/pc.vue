<script>
  export default {
    name: 'ErStaticText',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  const props = defineProps(['data', 'params']);
</script>
<template>
  <div
    class="w-full select-none break-words px-1 py-0.5 leading-snug"
    :style="{
      textAlign: data?.options?.align || 'center',
      fontSize: (data?.options?.fontSize || 14) + 'px',
      fontWeight: data?.options?.bold ? 600 : 400,
      color: data?.options?.color || 'var(--el-text-color-primary)',
    }"
  >
    {{ data?.options?.text || data?.label || '静态文本' }}
  </div>
</template>
