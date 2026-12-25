<template>
  <div class="w-full space-y-2">
    <div v-if="!rows.length" class="text-xs text-slate-400">{{ emptyText || $t('bpm.k0787') }}</div>
    <div v-for="(row, idx) in rows" :key="idx" class="flex items-center gap-2">
      <el-input v-model="row.key" :placeholder="keyPlaceholder" style="width: 200px" />
      <el-input v-model="row.value" :placeholder="valuePlaceholder" class="flex-1">
        <template #append>
          <VarInsertDropdown :items="insertVars" @insert="(t) => insertAt(row, t)" />
        </template>
      </el-input>
      <el-button link type="danger" :icon="Delete" @click="removeRow(idx)" />
    </div>
    <el-button link type="primary" :icon="Plus" @click="addRow">{{ addText || $t('bpm.k0928') }}</el-button>
    <div v-if="tip" class="text-xs text-slate-400">{{ tip }}</div>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { Delete, Plus } from '@element-plus/icons-vue';
  import VarInsertDropdown from './VarInsertDropdown.vue';

  const props = defineProps({
    modelValue: { type: Array, default: () => [] },
    insertVars: { type: Array, default: () => [] },
    keyPlaceholder: { type: String, default: '参数名' },
    valuePlaceholder: { type: String, default: '值' },
    addText: { type: String, default: '' },
    emptyText: { type: String, default: '' },
    /** key 允许为空场景的提示（如请求头） */
    allowEmptyKeyTip: { type: String, default: '' },
  });
  const emit = defineEmits(['update:modelValue']);
  const rows = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));
  const tip = computed(() => props.allowEmptyKeyTip);

  const addRow = () => {
    emit('update:modelValue', [...rows.value, { key: '', value: '' }]);
  };
  const removeRow = (idx) => {
    emit('update:modelValue', rows.value.filter((_, i) => i !== idx));
  };

  // 手输为主，点「变量」把占位符补到值末尾（自定义输入模式下支持系统字段选择）
  const insertAt = (row, token) => {
    row.value = String(row.value || '') + token;
  };
</script>
