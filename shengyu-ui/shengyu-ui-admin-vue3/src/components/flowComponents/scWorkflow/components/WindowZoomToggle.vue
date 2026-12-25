<template>
  <el-tooltip :content="modelValue ? $t('bpm.k1360') : $t('bpm.k0738')" placement="bottom">
    <el-button
      link
      class="ml-2 inline-flex items-center text-slate-500 hover:text-indigo-600"
      @click="$emit('update:modelValue', !modelValue)"
    >
      <el-icon :size="16">
        <FullScreen v-if="!modelValue" />
        <Aim v-else />
      </el-icon>
    </el-button>
  </el-tooltip>
</template>

<script setup>
  import { FullScreen, Aim } from '@element-plus/icons-vue';

  defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
  });

  defineEmits(['update:modelValue']);
</script>
