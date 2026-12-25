<template>
  <div class="w-full space-y-2">
    <div class="rounded border border-slate-200 bg-slate-50 px-2.5 py-1.5 text-[11px] leading-4 text-slate-500">
      <b>{{ $t('bpm.k0775') }}</b>{{ $t('bpm.k0505') }}
      <b>{{ $t('bpm.k1126') }}</b>{{ $t('bpm.k1482') }}
      <b>{{ $t('bpm.k1040') }}</b>{{ $t('bpm.k1483') }}
      <b>{{ $t('bpm.k0365') }}</b>{{ $t('bpm.k1484') }}
    </div>
    <div v-if="!rows.length" class="py-1 text-xs text-slate-400">{{ emptyText || $t('bpm.k0786') }}</div>
    <div v-for="(row, idx) in rows" :key="idx" class="flex items-center gap-2">
      <el-select
        v-if="paramOptions && paramOptions.length"
        v-model="row.targetKey"
        filterable
        :allow-create="allowCustomParam"
        default-first-option
        :size="size"
        :placeholder="paramPlaceholder || $t('bpm.k1376')"
        class="param-target"
        @change="emitChange"
      >
        <el-option v-for="p in paramOptions" :key="p.key" :label="`${p.label || p.key}`" :value="p.key">
          <div class="flex items-center justify-between gap-3">
            <span>{{ p.label || p.key }}</span>
            <span class="font-mono text-xs text-slate-400">{{ p.key }}</span>
          </div>
        </el-option>
      </el-select>
      <el-input
        v-else
        v-model="row.targetKey"
        :size="size"
        :placeholder="paramPlaceholder || $t('bpm.k0683')"
        class="param-target"
        @change="emitChange"
      />
      <el-tooltip v-if="paramHelp" :content="paramHelp" placement="top" :max-width="320">
        <el-icon class="shrink-0 cursor-help text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
      </el-tooltip>
      <span class="text-slate-400">←</span>
      <el-select v-model="row.sourceType" :size="size" class="param-type" @change="onTypeChange(row)">
        <el-option :label="formLabel" :value="formKey" />
        <el-option :label="$t('bpm.k1040')" :value="systemKey" />
        <el-option :label="$t('bpm.k0365')" :value="fixedKey" />
      </el-select>
      <FlowFieldSelect
        v-if="row.sourceType === formKey"
        v-model="row.sourceValue"
        :form-structure="formStructure"
        :include-system-vars="false"
        :size="size"
        :placeholder="$t('bpm.k1399')"
        class="flex-1"
      />
      <el-select
        v-else-if="row.sourceType === systemKey"
        v-model="row.sourceValue"
        :size="size"
        :placeholder="$t('bpm.k1394')"
        class="flex-1"
        @change="emitChange"
      >
        <el-option v-for="v in systemVars" :key="v.value" :label="v.label" :value="v.value">
          <span class="flex flex-col leading-4">
            <span>{{ v.label }} <code class="font-mono text-xs text-slate-400">{{ v.value }}</code></span>
            <span v-if="v.desc" class="text-[11px] text-slate-400">{{ v.desc }}</span>
          </span>
        </el-option>
      </el-select>
      <el-input v-else v-model="row.sourceValue" :size="size" :placeholder="$t('bpm.k0365')" class="flex-1" @change="emitChange" />
      <el-button link type="danger" :size="size" :icon="Delete" @click="removeRow(idx)" />
    </div>
    <div class="flex items-center gap-3">
      <el-button link type="primary" :size="size" :icon="Plus" @click="addRow">{{ addText || $t('bpm.k0929') }}</el-button>
      <el-button
        v-if="paramOptions && paramOptions.length && !rows.length"
        link
        type="success"
        :size="size"
        :icon="MagicStick"
        @click="autoFill"
      >
        {{ $t('bpm.k0677') }}
      </el-button>
    </div>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { Delete, MagicStick, Plus, QuestionFilled } from '@element-plus/icons-vue';
  import FlowFieldSelect from './FlowFieldSelect.vue';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: { type: Array, default: () => [] },
    formStructure: { type: Object, default: () => ({}) },
    /** 参数候选；传入后目标参数名改为下拉 */
    paramOptions: { type: Array, default: null },
    allowCustomParam: { type: Boolean, default: false },
    paramPlaceholder: { type: String, default: '' },
    paramHelp: { type: String, default: '' },
    systemVars: {
      type: Array,
      default: () => [
        { label: bt('bpm.k0889'), value: 'instanceId', desc: bt('bpm.k0591') },
        { label: bt('bpm.k0271'), value: 'startUserId', desc: bt('bpm.k0285') },
        { label: bt('bpm.k0274'), value: 'startUserName', desc: bt('bpm.k0292') },
        { label: bt('bpm.k0577'), value: 'operatorId', desc: bt('bpm.k0869') },
        { label: bt('bpm.k0579'), value: 'operatorName', desc: bt('bpm.k0322') },
        { label: bt('bpm.k0599'), value: 'nodeName', desc: bt('bpm.k1144') },
        { label: bt('bpm.k0468'), value: 'actionType', desc: bt('bpm.k1152') },
      ],
    },
    formKey: { type: String, default: 'formField' },
    systemKey: { type: String, default: 'systemVar' },
    fixedKey: { type: String, default: 'fixed' },
    formLabel: { type: String, default: '表单字段' },
    size: { type: String, default: 'default' },
    addText: { type: String, default: '' },
    emptyText: { type: String, default: '' },
  });
  const emit = defineEmits(['update:modelValue', 'change']);

  const rows = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));

  const emitChange = (next = rows.value) => emit('change', next);
  const addRow = () => {
    const next = [...rows.value, { targetKey: '', sourceType: props.formKey, sourceValue: '' }];
    emit('update:modelValue', next);
    emitChange(next);
  };
  const removeRow = (idx) => {
    const next = rows.value.filter((_, i) => i !== idx);
    emit('update:modelValue', next);
    emitChange(next);
  };
  const onTypeChange = (row) => {
    row.sourceValue = '';
    emitChange();
  };
  const autoFill = () => {
    const added = (props.paramOptions || []).map((p) => ({
      targetKey: p.key,
      sourceType: props.formKey,
      sourceValue: p.key,
    }));
    const next = [...rows.value, ...added];
    emit('update:modelValue', next);
    emitChange(next);
  };
</script>

<style scoped>
  .param-target {
    width: 170px;
    flex-shrink: 0;
  }
  .param-type {
    width: 110px;
    flex-shrink: 0;
  }
</style>
