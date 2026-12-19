<template>
  <div class="flex w-full min-w-0 items-center gap-1">
    <el-select
      :model-value="modelValue"
      filterable
      allow-create
      default-first-option
      clearable
      :size="size"
      :placeholder="placeholder"
      class="w-full min-w-0 flex-1"
      @update:model-value="handleChange"
    >
      <el-option-group v-for="group in computedGroups" :key="group.label" :label="group.label">
        <el-option
          v-for="item in group.options"
          :key="item.key"
          :label="item.label"
          :value="item.key"
        >
          <div class="flex items-center justify-between gap-3">
            <span class="truncate">{{ item.label }}</span>
            <span class="shrink-0 text-xs text-slate-400">{{ item.key }}</span>
          </div>
        </el-option>
      </el-option-group>
    </el-select>
    <el-tooltip
      v-if="isCustomValue"
      content="这不是表单字段，而是一个自定义变量：运行时从流程变量中取值。请确认流程中已有节点为它赋值，否则它将始终为空。"
      placement="top"
      :max-width="320"
    >
      <el-tag size="small" type="warning" effect="plain" class="shrink-0">自定义变量</el-tag>
    </el-tooltip>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { extractFormFieldGroups } from '../utils/formFields';

  const props = defineProps({
    modelValue: {
      type: [String, Number],
      default: '',
    },
    formStructure: {
      type: Object,
      default: () => ({}),
    },
    groups: {
      type: Array,
      default: null,
    },
    includeSubformCols: {
      type: Boolean,
      default: true,
    },
    includeSubformContainers: {
      type: Boolean,
      default: false,
    },
    includeSystemVars: {
      type: Boolean,
      default: true,
    },
    placeholder: {
      type: String,
      default: '选择字段，或直接输入变量名',
    },
    size: {
      type: String,
      default: 'default',
    },
  });

  const emit = defineEmits(['update:modelValue', 'select-meta']);

  const computedGroups = computed(() => {
    if (Array.isArray(props.groups)) {
      return props.groups;
    }
    return extractFormFieldGroups(props.formStructure, {
      includeSubformCols: props.includeSubformCols,
      includeSubformContainers: props.includeSubformContainers,
      includeSystemVars: props.includeSystemVars,
    });
  });

  /** 当前值不在已知字段/系统变量中：视为用户自由输入的自定义变量 */
  const isCustomValue = computed(() => {
    const val = props.modelValue;
    if (val === '' || val === null || val === undefined) return false;
    return !computedGroups.value.some((g) => (g.options || []).some((o) => o.key === val));
  });

  const handleChange = (val) => {
    emit('update:modelValue', val);
    let matched = null;
    for (const g of computedGroups.value) {
      const found = (g.options || []).find((o) => o.key === val);
      if (found) {
        matched = found;
        break;
      }
    }
    emit('select-meta', matched || { key: val, label: val });
  };
</script>
