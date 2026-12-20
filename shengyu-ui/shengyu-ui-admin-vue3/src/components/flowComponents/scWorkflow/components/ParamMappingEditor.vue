<template>
  <div class="w-full space-y-2">
    <div class="rounded border border-slate-200 bg-slate-50 px-2.5 py-1.5 text-[11px] leading-4 text-slate-500">
      <b>映射规则：</b>左侧「参数名」= 动作接收的入参名（数据源入参 / 接口参数，由数据源「入参定义」或接口文档决定）；
      右侧「取值来源」三选一 ——
      <b>表单字段</b>：取主表 / 明细表字段的填写值（按字段标识引用）；
      <b>系统变量</b>：审批时取流程真实值（实例ID / 发起人 / 当前审批人等，见下拉说明）；
      <b>固定值</b>：每次执行都传这个常量。审批过程中取不到的变量（如实例尚未创建）会以空值传入。
    </div>
    <div v-if="!rows.length" class="py-1 text-xs text-slate-400">{{ emptyText || '暂无参数映射，点击下方「添加参数映射」' }}</div>
    <div v-for="(row, idx) in rows" :key="idx" class="flex items-center gap-2">
      <el-select
        v-if="paramOptions && paramOptions.length"
        v-model="row.targetKey"
        filterable
        :allow-create="allowCustomParam"
        default-first-option
        :size="size"
        :placeholder="paramPlaceholder || '选择参数名'"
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
        :placeholder="paramPlaceholder || '接口/SQL 参数名'"
        class="param-target"
        @change="emitChange"
      />
      <el-tooltip v-if="paramHelp" :content="paramHelp" placement="top" :max-width="320">
        <el-icon class="shrink-0 cursor-help text-[14px] text-slate-400 hover:text-indigo-500"><QuestionFilled /></el-icon>
      </el-tooltip>
      <span class="text-slate-400">←</span>
      <el-select v-model="row.sourceType" :size="size" class="param-type" @change="onTypeChange(row)">
        <el-option :label="formLabel" :value="formKey" />
        <el-option label="系统变量" :value="systemKey" />
        <el-option label="固定值" :value="fixedKey" />
      </el-select>
      <FlowFieldSelect
        v-if="row.sourceType === formKey"
        v-model="row.sourceValue"
        :form-structure="formStructure"
        :include-system-vars="false"
        :size="size"
        placeholder="选择表单字段或输入变量"
        class="flex-1"
      />
      <el-select
        v-else-if="row.sourceType === systemKey"
        v-model="row.sourceValue"
        :size="size"
        placeholder="选择系统变量"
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
      <el-input v-else v-model="row.sourceValue" :size="size" placeholder="固定值" class="flex-1" @change="emitChange" />
      <el-button link type="danger" :size="size" :icon="Delete" @click="removeRow(idx)" />
    </div>
    <div class="flex items-center gap-3">
      <el-button link type="primary" :size="size" :icon="Plus" @click="addRow">{{ addText || '添加参数映射' }}</el-button>
      <el-button
        v-if="paramOptions && paramOptions.length && !rows.length"
        link
        type="success"
        :size="size"
        :icon="MagicStick"
        @click="autoFill"
      >
        按数据源参数一键填入
      </el-button>
    </div>
  </div>
</template>

<script setup>
  import { computed } from 'vue';
  import { Delete, MagicStick, Plus, QuestionFilled } from '@element-plus/icons-vue';
  import FlowFieldSelect from './FlowFieldSelect.vue';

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
        { label: '流程实例ID', value: 'instanceId', desc: '当前流程实例的唯一ID；发起单尚未生成实例时为空' },
        { label: '发起人ID', value: 'startUserId', desc: '发起流程的用户ID（实例创建人）；发起单场景=当前填单人' },
        { label: '发起人姓名', value: 'startUserName', desc: '取发起人的姓名；与 startUserNickname / ${sys.startUserNickname} 等价（历史命名，存量配置兼容保留，新配置建议用 startUserNickname）' },
        { label: '当前审批人ID', value: 'operatorId', desc: '正在执行当前节点动作的用户（同意/拒绝操作的人）ID' },
        { label: '当前审批人姓名', value: 'operatorName', desc: '同「当前审批人ID」，取该用户的姓名' },
        { label: '当前节点名称', value: 'nodeName', desc: '触发动作时流程所在的节点名称，如「部门经理审批」' },
        { label: '审批操作类型', value: 'actionType', desc: '触发本次动作的操作：agree（同意）/ reject（拒绝）等' },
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
