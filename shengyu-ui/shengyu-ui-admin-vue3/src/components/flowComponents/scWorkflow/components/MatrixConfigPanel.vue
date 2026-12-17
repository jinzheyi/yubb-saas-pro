<template>
  <div class="matrix-config-panel w-full space-y-3 rounded-lg border border-slate-200 bg-slate-50/70 p-3">
    <div class="flex items-center justify-between gap-2">
      <el-select
        :model-value="matrixConfig.matrixCode"
        placeholder="请选择多维审批矩阵"
        filterable
        clearable
        style="flex: 1"
        @update:model-value="onMatrixCodeChange"
      >
        <el-option
          v-for="m in matrixList"
          :key="m.matrixCode"
          :label="`${m.matrixName} (${m.matrixCode})${m.status === 1 ? ' [已停用]' : ''}`"
          :value="m.matrixCode"
        />
      </el-select>
      <FieldHelpTip content="审批矩阵可根据发起人部门、金额区间、表单字段等多维度条件动态计算审批人；也可在「审批矩阵规则中心」中统一维护。" />
      <el-button type="primary" plain size="small" @click="openCreateMatrix">新建矩阵</el-button>
      <el-button v-if="selectedMatrixId" plain size="small" @click="openEditMatrix(selectedMatrixId)">编辑 / 试算</el-button>
    </div>

    <!-- 停用状态告警 -->
    <el-alert
      v-if="selectedMatrix?.status === 1"
      type="warning"
      :closable="false"
      show-icon
      title="当前引用的审批矩阵处于「停用」状态，流程运行时将自动降级路由给下方配置的兜底审批人！"
    />

    <!-- 目标结果列选择（多结果列矩阵） -->
    <div v-if="selectedOutputs.length > 0" class="flex items-center gap-2 rounded bg-white p-2.5 border border-slate-100">
      <span class="text-[12px] font-medium text-slate-600 shrink-0">取矩阵结果列</span>
      <FieldHelpTip content="当同一张矩阵维护了多个审批人列（如部门经理、财务负责人）时，指定当前节点取哪一列作为审批人。" />
      <el-select
        :model-value="matrixConfig.targetOutputKey || selectedOutputs[0]?.key"
        placeholder="选择结果列"
        size="small"
        style="flex: 1"
        @update:model-value="onOutputKeyChange"
      >
        <el-option v-for="col in selectedOutputs" :key="col.key" :label="`${col.label} (${col.key})`" :value="col.key" />
      </el-select>
    </div>

    <div v-if="selectedDimensions.length > 0" class="space-y-2 rounded bg-white p-2.5 border border-slate-100">
      <div class="flex items-center gap-1 text-[12px] font-medium text-slate-600">
        <span>输入维度映射（矩阵维度 ← 表单字段）</span>
        <FieldHelpTip content="若维度是「发起人部门(startDeptId)」或「发起人(startUserId)」，系统会自动读取无需映射；表单字段维度请在此选择对应表单字段或手动输入变量Key。" />
      </div>
      <div v-for="dim in selectedDimensions" :key="dim" class="flex items-center gap-2">
        <el-tag size="small" type="info">{{ getDimLabel(dim) }}</el-tag>
        <span class="text-slate-400">←</span>
        <el-select
          :model-value="matrixConfig.inputMapping?.[dim] || ''"
          placeholder="选择表单字段或输入自定义Key（组织维度留空自动获取）"
          filterable
          allow-create
          default-first-option
          clearable
          size="small"
          style="flex: 1"
          @update:model-value="(val) => onMappingChange(dim, val)"
        >
          <el-option v-for="f in formFields" :key="f.key" :label="`${f.label} (${f.key})`" :value="f.key" />
        </el-select>
      </div>
    </div>

    <div>
      <div class="mb-1 flex items-center gap-1 text-[12px] font-medium text-slate-600">
        <span>未命中兜底审批人（防流程卡死）</span>
        <FieldHelpTip content="当表单数据未命中矩阵中任何一条规则行、或矩阵处于停用状态时，系统将自动降级路由给这里配置的兜底审批人，避免流程卡死。" />
      </div>
      <el-select
        :model-value="matrixConfig.fallbackUserIds || []"
        multiple
        filterable
        placeholder="当所有矩阵规则行均未命中时，自动路由给兜底人"
        style="width: 100%"
        @update:model-value="onFallbackChange"
      >
        <el-option v-for="u in userOptions" :key="u.id" :label="u.nickname" :value="String(u.id)" />
      </el-select>
    </div>

    <MatrixEditorDialog
      v-model="editorVisible"
      :matrix-id="editingId"
      :form-fields="formFields"
      @saved="onMatrixSaved"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { defHttp } from '@/config/axios/defHttpCompat';
import { getSimpleUserList } from '@/api/system/user';
import FieldHelpTip from './FieldHelpTip.vue';
import MatrixEditorDialog from './MatrixEditorDialog.vue';

const props = defineProps<{
  modelValue?: Record<string, any>;
  formFields?: Array<{ key: string; label: string }>;
}>();

const emit = defineEmits(['update:modelValue']);

const matrixList = ref<any[]>([]);
const userOptions = ref<any[]>([]);
const editorVisible = ref(false);
const editingId = ref<number | undefined>(undefined);

const DIM_NAME_MAP: Record<string, string> = {
  startDeptId: '发起人部门',
  deptId: '部门ID',
  startUserId: '发起人',
  amount: '金额区间',
  bizType: '业务类型',
};

const matrixConfig = computed(() => props.modelValue || { matrixCode: '', targetOutputKey: '', inputMapping: {}, fallbackUserIds: [] });

const selectedMatrix = computed(() =>
  matrixList.value.find((m) => m.matrixCode === matrixConfig.value.matrixCode)
);
const selectedMatrixId = computed(() => selectedMatrix.value?.id);
const selectedDimensions = computed<string[]>(() => {
  const raw = selectedMatrix.value?.dimensionsJson;
  if (!raw) return [];
  try {
    return JSON.parse(raw) || [];
  } catch {
    return [];
  }
});
const selectedOutputs = computed<Array<{ key: string; label: string }>>(() => {
  const raw = selectedMatrix.value?.outputsJson;
  if (!raw) return [];
  try {
    const arr = JSON.parse(raw);
    return Array.isArray(arr) ? arr : [];
  } catch {
    return [];
  }
});

const getDimLabel = (dim: string) => {
  const f = (props.formFields || []).find((x) => x.key === dim);
  if (f) return `${f.label} (${f.key})`;
  return DIM_NAME_MAP[dim] ? `${DIM_NAME_MAP[dim]} (${dim})` : dim;
};

const loadData = async () => {
  const [matrices, users] = await Promise.all([
    defHttp.get({ url: '/bpm/matrix/list' }).catch(() => []),
    userOptions.value.length ? Promise.resolve(userOptions.value) : getSimpleUserList().catch(() => []),
  ]);
  matrixList.value = matrices || [];
  userOptions.value = users || [];
};

const emitUpdate = (patch: Record<string, any>) => {
  emit('update:modelValue', {
    matrixCode: matrixConfig.value.matrixCode || '',
    targetOutputKey: matrixConfig.value.targetOutputKey || '',
    inputMapping: { ...(matrixConfig.value.inputMapping || {}) },
    fallbackUserIds: [...(matrixConfig.value.fallbackUserIds || [])],
    ...patch,
  });
};

const onMatrixCodeChange = (val: string) => {
  const m = matrixList.value.find((x) => x.matrixCode === val);
  let firstOut = '';
  const autoMapping: Record<string, string> = {};
  try {
    const outs = m?.outputsJson ? JSON.parse(m.outputsJson) : [];
    if (Array.isArray(outs) && outs.length) firstOut = outs[0].key;
    const dims = m?.dimensionsJson ? JSON.parse(m.dimensionsJson) : [];
    if (Array.isArray(dims)) {
      dims.forEach((dim: string) => {
        if (dim === 'startDeptId' || dim === 'startUserId') return;
        const matched = (props.formFields || []).find((f) => f.key === dim || f.label === DIM_NAME_MAP[dim]);
        if (matched) autoMapping[dim] = matched.key;
      });
    }
  } catch {
    // ignore
  }
  emitUpdate({ matrixCode: val || '', targetOutputKey: firstOut, inputMapping: autoMapping });
};
const onOutputKeyChange = (val: string) => emitUpdate({ targetOutputKey: val || '' });
const onMappingChange = (dim: string, val: string) => {
  const next = { ...(matrixConfig.value.inputMapping || {}), [dim]: val };
  emitUpdate({ inputMapping: next });
};
const onFallbackChange = (vals: string[]) => emitUpdate({ fallbackUserIds: vals || [] });

const openCreateMatrix = () => {
  editingId.value = undefined;
  editorVisible.value = true;
};

const openEditMatrix = (id: number) => {
  editingId.value = id;
  editorVisible.value = true;
};

const onMatrixSaved = async (savedCode: string) => {
  await loadData();
  if (savedCode) onMatrixCodeChange(savedCode);
};

onMounted(loadData);
</script>
