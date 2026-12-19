<template>
  <div class="condition-builder">
    <!-- 分组模式：分支节点 conditionList = [[{field, operator, value}], ...]，组内且、组间或 -->
    <template v-if="mode === 'groups'">
      <div class="top-tips">
        满足以下条件时进入当前分支
        <span class="ml-1 inline-flex items-center">
          <el-tooltip
            placement="top"
            effect="dark"
            :max-width="360"
            content="条件规则：多个条件组之间是「或」关系（任一组满足即命中），组内多行是「且」关系（组内全部满足才算命中）。字段下拉=主表/明细表的表单字段（也可输入自定义变量Key）；选了下拉类字段后「值」会自动列出候选项（含数据源选项，显示选项文案、可搜索、可手输兜底），提交时按选项的值参与比较。"
          >
            <el-icon class="cursor-help align-middle text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
          </el-tooltip>
        </span>
      </div>
      <template v-for="(group, groupIdx) in safeGroups" :key="groupIdx">
        <div v-if="groupIdx !== 0" class="or-branch-link-tip">或满足</div>
        <div class="condition-group-editor">
          <div class="header">
            <span>条件组 {{ groupIdx + 1 }}</span>
            <div title="删除条件组" @click="removeGroup(groupIdx)">
              <el-icon class="condition-delete-icon"><Delete /></el-icon>
            </div>
          </div>
          <div class="main-content">
            <div class="condition-content-box cell-box">
              <div>条件字段</div>
              <div>运算符</div>
              <div>值</div>
            </div>
            <div v-for="(cond, idx) in group" :key="idx" class="condition-content">
              <div class="condition-relation">
                <span>{{ idx === 0 ? '当' : '且' }}</span>
                <div v-if="group.length > 1" title="删除条件" @click="removeCondition(groupIdx, idx)">
                  <el-icon class="condition-delete-icon"><Delete /></el-icon>
                </div>
              </div>
              <div class="condition-content">
                <div class="condition-content-box">
                  <FlowFieldSelect
                    v-model="cond.field"
                    :form-structure="formStructure"
                    placeholder="选择表单字段或输入自定义变量"
                    @select-meta="(meta) => (cond.label = meta?.label || cond.field)"
                  />
                  <el-select v-model="cond.operator" placeholder="请选择表达式">
                    <el-option v-for="op in branchOperators" :key="op.value" :label="op.label" :value="op.value" />
                  </el-select>
                  <el-select
                    v-if="optionsOf(cond.field).length > 0"
                    v-model="cond.value"
                    filterable
                    allow-create
                    default-first-option
                    clearable
                    placeholder="请选择选项值（支持输入）"
                    @change="emitChange()"
                  >
                    <el-option
                      v-for="opt in optionsOf(cond.field)"
                      :key="opt.value"
                      :label="`${opt.label} (${opt.value})`"
                      :value="opt.value"
                    />
                  </el-select>
                  <el-input v-else v-model="cond.value" placeholder="值" />
                </div>
              </div>
            </div>
          </div>
          <div class="sub-content">
            <el-button link type="primary" icon="Plus" @click="addCondition(groupIdx)">添加条件</el-button>
          </div>
        </div>
      </template>
      <el-button style="width: 100%" type="info" icon="Plus" text bg @click="addGroup">添加条件组</el-button>
    </template>

    <!-- 扁平模式：处理器 conditions = [{field, op, valueType, value}] + conditionLogic -->
    <div v-else class="condition-builder__flat">
      <div class="flex items-center gap-2 text-[12px] text-slate-600">
        <span>匹配逻辑：</span>
        <el-tooltip
          placement="top"
          effect="dark"
          :max-width="360"
          content="处理器动作执行前先按这里的条件判断，不满足则跳过本次动作。字段下拉=主表/明细表的表单字段（也可输入自定义变量Key）；值来源可选固定值或对比另一个表单字段；下拉类字段的候选项自动枚举（含数据源选项，显示文案、可手输）。"
        >
          <el-icon class="cursor-help align-middle text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
        </el-tooltip>
        <el-radio-group :model-value="logic" size="small" @update:model-value="(v) => emit('update:logic', v)">
          <el-radio label="AND">满足全部条件 (且)</el-radio>
          <el-radio label="OR">满足任一条件 (或)</el-radio>
        </el-radio-group>
      </div>
      <div v-for="(cond, idx) in flatList" :key="idx" class="flex items-center gap-2">
        <FlowFieldSelect
          v-model="cond.field"
          :form-structure="formStructure"
          placeholder="选择表单字段或输入自定义Key"
          size="small"
          style="width: 210px"
          @update:model-value="() => onFlatFieldChange(cond)"
        />
        <el-select v-model="cond.op" size="small" style="width: 115px" @change="onFlatOpChange(cond)">
          <el-option v-for="op in flatOperators" :key="op.value" :label="op.label" :value="op.value" />
        </el-select>
        <template v-if="cond.op !== 'empty' && cond.op !== 'not_empty'">
          <el-select v-model="cond.valueType" size="small" style="width: 92px" @change="cond.value = ''">
            <el-option label="固定值" value="fixed" />
            <el-option label="表单字段" value="field" />
          </el-select>
          <FlowFieldSelect
            v-if="cond.valueType === 'field'"
            v-model="cond.value"
            :form-structure="formStructure"
            placeholder="选择对比字段"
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
            placeholder="请选择选项（支持多选或输入）"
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
            placeholder="请选择选项值"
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
        <span v-else class="flex-1 text-[12px] text-slate-400">无需填写比较值</span>
        <el-button link type="danger" size="small" :icon="Delete" @click="removeFlat(idx)" />
      </div>
      <el-button link type="primary" size="small" :icon="Plus" @click="addFlat">添加条件</el-button>
    </div>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { Delete, Plus, QuestionFilled } from '@element-plus/icons-vue';
  import FlowFieldSelect from './FlowFieldSelect.vue';
  import { operatorType } from '../nodes/config';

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
    { label: '等于 (=)', value: 'eq' },
    { label: '不等于 (!=)', value: 'ne' },
    { label: '大于 (>)', value: 'gt' },
    { label: '大于等于 (>=)', value: 'gte' },
    { label: '小于 (<)', value: 'lt' },
    { label: '小于等于 (<=)', value: 'lte' },
    { label: '包含文本', value: 'contains' },
    { label: '属于集合 (IN)', value: 'in' },
    { label: '为空', value: 'empty' },
    { label: '不为空', value: 'not_empty' },
  ];

  const safeGroups = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));
  const flatList = computed(() => (Array.isArray(props.modelValue) ? props.modelValue : []));

  const emitChange = () => emit('update:modelValue', props.modelValue);

  const addGroup = () => {
    const list = Array.isArray(props.modelValue) ? props.modelValue : [];
    list.push([{ field: '', operator: '==', value: '', label: '', type: 'form' }]);
    emit('update:modelValue', list);
  };

  const removeGroup = (groupIdx) => {
    const list = Array.isArray(props.modelValue) ? props.modelValue : [];
    list.splice(groupIdx, 1);
    if (!list.length) {
      list.push([{ field: '', operator: '==', value: '', label: '', type: 'form' }]);
    }
    emit('update:modelValue', list);
  };

  const addCondition = (groupIdx) => {
    const group = safeGroups.value[groupIdx];
    if (!Array.isArray(group)) return;
    group.push({ field: '', operator: '==', value: '', label: '', type: 'form' });
    emitChange();
  };

  const removeCondition = (groupIdx, idx) => {
    const group = safeGroups.value[groupIdx];
    if (!Array.isArray(group) || group.length <= 1) return;
    group.splice(idx, 1);
    emitChange();
  };

  const addFlat = () => {
    const list = Array.isArray(props.modelValue) ? props.modelValue : [];
    list.push({ field: '', op: 'eq', valueType: 'fixed', value: '' });
    emit('update:modelValue', list);
  };

  const removeFlat = (idx) => {
    const list = Array.isArray(props.modelValue) ? props.modelValue : [];
    list.splice(idx, 1);
    emit('update:modelValue', list);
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
      border: 1px solid #e4e7ed;
      border-radius: 6px;
      padding: 10px;
      background: #fff;

      .header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        margin-bottom: 8px;
        font-weight: 500;
        color: #303133;
      }

      .condition-content-box {
        display: grid;
        grid-template-columns: 1fr 150px 1fr;
        gap: 8px;
        align-items: center;

        &.cell-box {
          color: #909399;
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
