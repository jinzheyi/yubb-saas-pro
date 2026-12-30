<template>
  <div class="condition-builder">
    <!-- 分组模式：分支节点 conditionList = [[{field, operator, value}], ...]，组内且、组间或 -->
    <template v-if="mode === 'groups'">
      <div class="top-tips">
        {{ $t('bpm.k0946') }}
        <span class="ml-1 inline-flex items-center">
          <el-tooltip
            placement="top"
            effect="dark"
            :max-width="360"
            :content="$t('bpm.k0838')"
          >
            <el-icon class="cursor-help align-middle text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
          </el-tooltip>
        </span>
      </div>
      <template v-for="(group, groupIdx) in safeGroups" :key="groupIdx">
        <div v-if="groupIdx !== 0" class="or-branch-link-tip">{{ $t('bpm.k0628') }}</div>
        <div class="condition-group-editor">
          <div class="header">
            <span>条件组 {{ groupIdx + 1 }}</span>
            <div :title="$t('bpm.k0229')" @click="removeGroup(groupIdx)">
              <el-icon class="condition-delete-icon"><Delete /></el-icon>
            </div>
          </div>
          <div class="main-content">
            <div class="condition-content-box cell-box">
              <div>{{ $t('bpm.k0836') }}</div>
              <div>{{ $t('bpm.k1345') }}</div>
              <div>{{ $t('bpm.k0148') }}</div>
            </div>
            <div v-for="(cond, idx) in group" :key="idx" class="condition-content">
              <div class="condition-relation">
                <span>{{ idx === 0 ? $t('bpm.k0573') : $t('bpm.k0076') }}</span>
                <div v-if="group.length > 1" :title="$t('bpm.k0228')" @click="removeCondition(groupIdx, idx)">
                  <el-icon class="condition-delete-icon"><Delete /></el-icon>
                </div>
              </div>
              <div class="condition-content">
                <div class="condition-content-box">
                  <FlowFieldSelect
                    v-model="cond.field"
                    :form-structure="formStructure"
                    :placeholder="$t('bpm.k1401')"
                    @select-meta="(meta) => (cond.label = meta?.label || cond.field)"
                  />
                  <el-select v-model="cond.operator" :placeholder="$t('bpm.k1287')">
                    <el-option v-for="op in branchOperators" :key="op.value" :label="$t(op.label)" :value="op.value" />
                  </el-select>
                  <el-select
                    v-if="optionsOf(cond.field).length > 0"
                    v-model="cond.value"
                    filterable
                    allow-create
                    default-first-option
                    clearable
                    :placeholder="$t('bpm.k1297')"
                    @change="emitChange()"
                  >
                    <el-option
                      v-for="opt in optionsOf(cond.field)"
                      :key="opt.value"
                      :label="`${opt.label} (${opt.value})`"
                      :value="opt.value"
                    />
                  </el-select>
                  <el-input v-else v-model="cond.value" :placeholder="$t('bpm.k0148')" />
                </div>
              </div>
            </div>
          </div>
          <div class="sub-content">
            <el-button link type="primary" icon="Plus" @click="addCondition(groupIdx)">{{ $t('bpm.k0935') }}</el-button>
          </div>
        </div>
      </template>
      <el-button style="width: 100%" type="info" icon="Plus" text bg @click="addGroup">{{ $t('bpm.k0936') }}</el-button>
    </template>

    <!-- 扁平模式：处理器 conditions = [{field, op, valueType, value}] + conditionLogic -->
    <div v-else class="condition-builder__flat">
      <div class="flex items-center gap-2 text-[12px] text-slate-600">
        <span>{{ $t('bpm.k0255') }}</span>
        <el-tooltip
          placement="top"
          effect="dark"
          :max-width="360"
          :content="$t('bpm.k0380')"
        >
          <el-icon class="cursor-help align-middle text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
        </el-tooltip>
        <el-radio-group :model-value="logic" size="small" @update:model-value="(v) => emit('update:logic', v)">
          <el-radio value="AND">{{ $t('bpm.k0949') }}</el-radio>
          <el-radio value="OR">{{ $t('bpm.k0948') }}</el-radio>
        </el-radio-group>
      </div>
      <div v-for="(cond, idx) in flatList" :key="idx" class="flex items-center gap-2">
        <FlowFieldSelect
          v-model="cond.field"
          :form-structure="formStructure"
          :placeholder="$t('bpm.k1400')"
          size="small"
          style="width: 210px"
          @update:model-value="() => onFlatFieldChange(cond)"
        />
        <el-select v-model="cond.op" size="small" style="width: 115px" @change="onFlatOpChange(cond)">
          <el-option v-for="op in flatOperators" :key="op.value" :label="op.label" :value="op.value" />
        </el-select>
        <template v-if="cond.op !== 'empty' && cond.op !== 'not_empty'">
          <el-select v-model="cond.valueType" size="small" style="width: 92px" @change="cond.value = ''">
            <el-option :label="$t('bpm.k0365')" value="fixed" />
            <el-option :label="$t('bpm.k1126')" value="field" />
          </el-select>
          <FlowFieldSelect
            v-if="cond.valueType === 'field'"
            v-model="cond.value"
            :form-structure="formStructure"
            :placeholder="$t('bpm.k1382')"
            size="small"
            class="flex-1"
          />
          <el-select
            v-else-if="optionsOf(cond.field).length > 0 && (cond.op === 'in' || cond.op === 'not_in')"
            :model-value="splitCommaValues(cond.value)"
            multiple
            filterable
            allow-create
            default-first-option
            :placeholder="$t('bpm.k1298')"
            size="small"
            class="flex-1"
            @update:model-value="(vals) => (cond.value = joinCommaValues(vals))"
          >
            <el-option
              v-for="opt in optionsOf(cond.field)"
              :key="opt.value"
              :label="`${opt.label} (${opt.value})`"
              :value="opt.value"
            />
          </el-select>
          <el-select
            v-else-if="optionsOf(cond.field).length > 0"
            v-model="cond.value"
            filterable
            allow-create
            default-first-option
            :placeholder="$t('bpm.k1296')"
            size="small"
            class="flex-1"
          >
            <el-option
              v-for="opt in optionsOf(cond.field)"
              :key="opt.value"
              :label="`${opt.label} (${opt.value})`"
              :value="opt.value"
            />
          </el-select>
          <el-input
            v-else
            v-model="cond.value"
            :placeholder="cond.op === 'in' || cond.op === 'not_in' ? '多个值用英文逗号分隔' : '比较值'"
            size="small"
            class="flex-1"
          />
        </template>
        <span v-else class="flex-1 text-[12px] text-slate-400">{{ $t('bpm.k0770') }}</span>
        <el-button link type="danger" size="small" :icon="Delete" @click="removeFlat(idx)" />
      </div>
      <el-button link type="primary" size="small" :icon="Plus" @click="addFlat">{{ $t('bpm.k0935') }}</el-button>
    </div>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { Delete, Plus, QuestionFilled } from '@element-plus/icons-vue';
  import FlowFieldSelect from './FlowFieldSelect.vue';
  import { operatorType } from '../nodes/config';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: {
      type: Array,
      default: () => [],
    },
    // groups：分支节点 conditionList（二维数组）；flat：处理器 conditions（一维数组）
    mode: {
      type: String,
      default: 'groups',
    },
    formStructure: {
      type: Object,
      default: () => ({}),
    },
    logic: {
      type: String,
      default: 'AND',
    },
    // 供 flat 模式按字段加载下拉选项（如字典/选项组件），由调用方注入
    optionsProvider: {
      type: Function,
      default: null,
    },
  });

  const emit = defineEmits(['update:modelValue', 'update:logic']);

  const branchOperators = operatorType;

  const flatOperators = [
    { label: bt('bpm.k1028'), value: 'eq' },
    { label: bt('bpm.k0066'), value: 'ne' },
    { label: bt('bpm.k0399'), value: 'gt' },
    { label: bt('bpm.k0401'), value: 'gte' },
    { label: bt('bpm.k0493'), value: 'lt' },
    { label: bt('bpm.k0495'), value: 'lte' },
    { label: bt('bpm.k0254'), value: 'contains' },
    { label: bt('bpm.k0500'), value: 'in' },
    { label: bt('bpm.k0088'), value: 'empty' },
    { label: bt('bpm.k0060'), value: 'not_empty' },
  ];

  const safeGroups = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));
  const flatList = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));

  const emitChange = () => emit('update:modelValue', Array.isArray(props.modelValue) ? [...props.modelValue] : []);

  const addGroup = () => {
    const next = [...safeGroups.value, [{ field: '', operator: '==', value: '', label: '', type: 'form' }]];
    emit('update:modelValue', next);
  };

  const removeGroup = (groupIdx) => {
    const next = safeGroups.value.filter((_, idx) => idx !== groupIdx);
    emit('update:modelValue', next);
  };

  const addCondition = (groupIdx) => {
    if (!Array.isArray(safeGroups.value[groupIdx])) return;
    const next = safeGroups.value.map((group, idx) =>
      idx === groupIdx
        ? [...group, { field: '', operator: '==', value: '', label: '', type: 'form' }]
        : group
    );
    emit('update:modelValue', next);
  };

  const removeCondition = (groupIdx, idx) => {
    const group = safeGroups.value[groupIdx];
    if (!Array.isArray(group) || group.length <= 1) return;
    const next = safeGroups.value.map((g, gi) => (gi === groupIdx ? g.filter((_, ci) => ci !== idx) : g));
    emit('update:modelValue', next);
  };

  const addFlat = () => {
    const next = [...flatList.value, { field: '', op: 'eq', valueType: 'fixed', value: '' }];
    emit('update:modelValue', next);
  };

  const removeFlat = (idx) => {
    const next = flatList.value.filter((_, i) => i !== idx);
    emit('update:modelValue', next);
  };

  const optionsOf = (fieldKey) => {
    if (typeof props.optionsProvider !== 'function') return [];
    try {
      const list = props.optionsProvider(fieldKey);
      return Array.isArray(list) ? list : [];
    } catch {
      return [];
    }
  };

  const onFlatFieldChange = (cond) => {
    cond.value = '';
    emitChange();
  };

  const onFlatOpChange = (cond) => {
    if (cond.op === 'empty' || cond.op === 'not_empty') {
      cond.value = '';
    } else if (cond.op !== 'in' && cond.op !== 'not_in' && typeof cond.value === 'string' && cond.value.includes(',')) {
      cond.value = cond.value.split(',')[0]?.trim() || '';
    }
    emitChange();
  };

  const splitCommaValues = (val) => {
    if (Array.isArray(val)) return val.map(String).filter(Boolean);
    if (val === undefined || val === null || val === '') return [];
    return String(val)
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
  };

  const joinCommaValues = (vals) => {
    return Array.isArray(vals)
      ? vals
          .map((v) => String(v).trim())
          .filter(Boolean)
          .join(',')
      : '';
  };
</script>

<style scoped lang="scss">
  .condition-builder {
    .top-tips {
      font-size: 13px;
      color: #606266;
      margin-bottom: 10px;
    }

    .or-branch-link-tip {
      display: flex;
      align-items: center;
      gap: 8px;
      margin: 8px 0;
      color: #909399;
      font-size: 12px;

      &::before,
      &::after {
        content: '';
        flex: 1;
        height: 1px;
        background: #dcdfe6;
      }
    }

    .condition-group-editor {
      border: 1px solid var(--el-border-color, #e4e7ed);
      border-radius: 6px;
      padding: 10px;
      background: var(--el-bg-color-overlay, #fff);

      .header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        margin-bottom: 8px;
        font-weight: 500;
        color: var(--el-text-color-primary, #303133);
      }

      .condition-content-box {
        display: grid;
        grid-template-columns: 1fr 150px 1fr;
        gap: 8px;
        align-items: center;

        &.cell-box {
          color: var(--el-text-color-secondary, #909399);
          font-size: 12px;
          margin-bottom: 6px;
        }
      }

      .condition-content {
        display: flex;
        align-items: center;
        gap: 8px;
        margin-bottom: 6px;
      }

      .condition-relation {
        display: flex;
        align-items: center;
        gap: 4px;
        width: 44px;
        flex-shrink: 0;
        color: #606266;
        font-size: 12px;
      }

      .sub-content {
        margin-top: 4px;
      }
    }

    .condition-delete-icon {
      cursor: pointer;
      color: #f56c6c;
    }

    &__flat {
      display: flex;
      flex-direction: column;
      gap: 8px;
    }
  }
</style>
