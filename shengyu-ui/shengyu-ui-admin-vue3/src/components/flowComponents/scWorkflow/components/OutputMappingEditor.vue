<template>
  <div class="w-full space-y-2">
    <div v-if="!rows.length" class="py-1 text-xs text-slate-400">{{ emptyText || $t('bpm.k0791') }}</div>
    <div v-for="(row, idx) in rows" :key="idx" class="flex items-center gap-2">
      <el-select
        v-model="row.sourceKey"
        filterable
        allow-create
        default-first-option
        clearable
        :size="size"
        :placeholder="$t('bpm.k1355')"
        class="output-source"
        @change="emitChange"
      >
        <el-option v-for="k in suggestedKeys" :key="k" :label="k" :value="k" />
      </el-select>
      <el-popover placement="bottom" :width="360" trigger="click">
        <template #reference>
          <el-tooltip :content="returnHelp || $t('bpm.k1035')" placement="top" :max-width="320">
            <el-icon class="shrink-0 cursor-pointer text-[14px] text-slate-400 hover:text-indigo-500"><MagicStick /></el-icon>
          </el-tooltip>
        </template>
        <div class="space-y-2 p-1">
          <div class="text-xs text-slate-600">{{ $t('bpm.k1036') }}</div>
          <el-input v-model="sampleJson" type="textarea" :rows="5" size="small" placeholder='{"erpOrderNo":"PO123","amount":100}' />
          <el-button type="primary" size="small" class="w-full" @click="extractSample">{{ $t('bpm.k0699') }}</el-button>
        </div>
      </el-popover>
      <span class="text-slate-400">→</span>
      <FlowFieldSelect
        v-model="row.targetField"
        :form-structure="formStructure"
        :include-system-vars="false"
        :size="size"
        :placeholder="$t('bpm.k0203')"
        class="flex-1"
      />
      <el-button link type="danger" :size="size" :icon="Delete" @click="removeRow(idx)" />
    </div>
    <el-button link type="primary" :size="size" :icon="Plus" @click="addRow">{{ addText || $t('bpm.k0925') }}</el-button>
  </div>
</template>

<script setup>
  import { ref, computed } from 'vue';
  import { Delete, MagicStick, Plus } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import FlowFieldSelect from './FlowFieldSelect.vue';
  import { extractJsonKeys } from '../utils/codeField.js';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: { type: Array, default: () => [] },
    formStructure: { type: Object, default: () => ({}) },
    size: { type: String, default: 'default' },
    addText: { type: String, default: '' },
    emptyText: { type: String, default: '' },
    returnHelp: { type: String, default: '' },
  });
  const emit = defineEmits(['update:modelValue', 'change']);

  const rows = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));
  const sampleJson = ref('');
  const suggestedKeys = ref([]);

  const emitChange = (next = rows.value) => emit('change', next);
  const addRow = () => {
    const next = [...rows.value, { sourceKey: '', targetField: '' }];
    emit('update:modelValue', next);
    emitChange(next);
  };
  const removeRow = (idx) => {
    const next = rows.value.filter((_, i) => i !== idx);
    emit('update:modelValue', next);
    emitChange(next);
  };
  const extractSample = () => {
    const keys = extractJsonKeys(sampleJson.value);
    if (!keys.length) {
      ElMessage.warning(bt('bpm.k0828'));
      return;
    }
    suggestedKeys.value = keys;
    ElMessage.success(`已提取 ${keys.length} 个字段，请在左侧下拉中选择`);
  };
</script>

<style scoped>
  .output-source {
    width: 220px;
    flex-shrink: 0;
  }
</style>
