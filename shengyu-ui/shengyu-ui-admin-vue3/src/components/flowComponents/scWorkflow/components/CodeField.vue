<template>
  <div class="code-field w-full">
    <div class="flex w-full items-center gap-1.5">
      <el-input
        ref="inputRef"
        :model-value="modelValue"
        :placeholder="placeholder || `如：${autoPrefix}_a1b2c3`"
        :disabled="disabled"
        :readonly="readonly && !customizing"
        :size="size"
        :validate-event="false"
        :class="{ 'code-field__readonly': readonly && !customizing }"
        class="flex-1"
        @update:model-value="onInput"
        @blur="onBlur"
      >
        <template v-if="modelValue" #suffix>
          <el-tooltip :content="$t('bpm.k0385')" placement="top">
            <el-icon class="cursor-pointer text-slate-400 hover:text-indigo-500" @click="copy"><CopyDocument /></el-icon>
          </el-tooltip>
        </template>
      </el-input>
      <el-tooltip v-if="help" :content="help" placement="top" :max-width="320">
        <el-icon class="shrink-0 cursor-help text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
      </el-tooltip>
      <el-button
        v-if="allowCustom && !disabled"
        link
        type="primary"
        :size="size"
        class="shrink-0"
        @click="toggleCustom"
      >
        {{ customizing ? $t('bpm.k0617') : $t('bpm.k1096') }}
      </el-button>
    </div>
    <div v-if="error" class="mt-1 text-xs leading-5 text-red-500">{{ error }}</div>
    <div v-else-if="hint" class="mt-1 text-xs leading-5 text-slate-400">{{ hint }}</div>
  </div>
</template>

<script setup>
  import { ref, watch } from 'vue';
  import { CopyDocument, QuestionFilled } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import { validateCodeFormat, generateCode } from '../utils/codeField.js';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: { type: String, default: '' },
    /** 关闭自定义后为只读（由系统生成） */
    allowCustom: { type: Boolean, default: false },
    disabled: { type: Boolean, default: false },
    /** 外部强制只读（如编辑态不可改） */
    readonly: { type: Boolean, default: false },
    size: { type: String, default: 'default' },
    placeholder: { type: String, default: '' },
    help: { type: String, default: '' },
    hint: { type: String, default: '' },
    autoPrefix: { type: String, default: 'item' },
    /** 异步唯一性校验：(value) => Promise<string|''>，返回中文原因 */
    checkUnique: { type: Function, default: null },
    /** 是否校验格式；参数名等允许点号的场景可关闭 */
    validateFormat: { type: Boolean, default: true },
  });
  const emit = defineEmits(['update:modelValue', 'change']);

  const inputRef = ref();
  const customizing = ref(false);
  const error = ref('');

  const formatError = (value) => {
    if (!props.validateFormat) return '';
    return value ? validateCodeFormat(value) : '';
  };

  const onInput = (val) => {
    const next = String(val ?? '').trim();
    emit('update:modelValue', next);
    error.value = formatError(next);
  };

  const onBlur = async () => {
    const val = String(props.modelValue ?? '');
    const fmt = formatError(val);
    if (fmt) {
      error.value = fmt;
      return;
    }
    if (val && props.checkUnique) {
      try {
        const reason = await props.checkUnique(val);
        if (reason) error.value = reason;
        else error.value = '';
      } catch {
        error.value = '';
      }
      return;
    }
    error.value = '';
    emit('change', val);
  };

  const toggleCustom = () => {
    customizing.value = !customizing.value;
    if (!customizing.value) {
      const nextCode = generateCode(props.autoPrefix || 'item');
      emit('update:modelValue', nextCode);
      error.value = '';
      emit('change', nextCode);
    }
  };

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(String(props.modelValue ?? ''));
      ElMessage.success(bt('bpm.k0517'));
    } catch {
      ElMessage.warning(bt('bpm.k0592'));
    }
  };

  watch(
    () => props.modelValue,
    (val) => {
      if (error.value && !formatError(val)) error.value = '';
    },
    { immediate: true }
  );

  defineExpose({ focus: () => inputRef.value?.focus?.() });
</script>

<style scoped>
  .code-field__readonly :deep(.el-input__inner) {
    color: var(--el-text-color-secondary);
    cursor: default;
  }
</style>
