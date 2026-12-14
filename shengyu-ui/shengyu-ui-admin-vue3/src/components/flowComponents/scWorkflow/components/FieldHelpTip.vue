<template>
  <el-tooltip :content="content" :placement="placement" effect="dark" :max-width="320">
    <el-icon class="ml-1 inline-flex cursor-help align-middle text-[14px] text-slate-400 transition-colors hover:text-indigo-500">
      <QuestionFilled />
    </el-icon>
  </el-tooltip>
</template>

<script setup>
  import { QuestionFilled } from '@element-plus/icons-vue';

  defineProps({
    content: {
      type: String,
      required: true,
    },
    placement: {
      type: String,
      default: 'top',
    },
  });
</script>
