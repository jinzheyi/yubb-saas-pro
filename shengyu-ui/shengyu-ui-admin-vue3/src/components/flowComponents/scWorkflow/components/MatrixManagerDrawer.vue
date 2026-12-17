<template>
  <el-drawer
    :model-value="modelValue"
    :size="isFullscreen ? '100%' : '960px'"
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-4">
        <span class="text-base font-semibold text-slate-800">多维审批矩阵规则中心</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <div class="mb-4 flex items-center justify-between gap-3">
      <el-input v-model="keyword" placeholder="搜索矩阵名称或编码..." clearable style="width: 280px" @keyup.enter="loadList" />
      <div class="flex items-center gap-2">
        <el-button @click="loadList">刷新</el-button>
        <el-button type="primary" @click="openCreate">+ 新建审批矩阵</el-button>
      </div>
    </div>

    <el-alert
      type="info"
      :closable="false"
      show-icon
      class="mb-4"
      title="对标泛微二维决策矩阵：支持多条件列（含下级部门/开闭区间/多值IN）与多结果列（一表同时维护部门经理、财务、分管总等），支持引用影响面排查与实时试算。"
    />

    <el-table v-loading="loading" :data="matrixList" border stripe>
      <el-table-column prop="matrixName" label="矩阵名称" min-width="150" />
      <el-table-column prop="matrixCode" label="矩阵编码" min-width="140" />
      <el-table-column label="条件维度" min-width="170">
        <template #default="{ row }">
          <el-tag v-for="d in parseJsonArray(row.dimensionsJson)" :key="d" size="small" class="mr-1 mb-1">
            {{ DIM_NAME_MAP[d] || d }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="输出审批人列" min-width="160">
        <template #default="{ row }">
          <template v-if="parseJsonArray(row.outputsJson).length > 0">
            <el-tag v-for="o in parseJsonArray(row.outputsJson)" :key="o.key" type="success" size="small" class="mr-1 mb-1">
              {{ o.label || o.key }}
            </el-tag>
          </template>
          <el-tag v-else type="info" size="small">默认审批人列</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="90" align="center">
        <template #default="{ row }">
          <el-switch
            :model-value="(row.status ?? 0) === 0"
            inline-prompt
            active-text="启用"
            inactive-text="停用"
            @change="(val) => toggleStatus(row, val)"
          />
        </template>
      </el-table-column>
      <el-table-column label="操作" width="250" fixed="right">
        <template #default="{ row }">
          <el-button link type="primary" size="small" @click="openEdit(row.id)">二维表编辑/试算</el-button>
          <el-button link type="success" size="small" @click="openClone(row.id)">克隆</el-button>
          <el-button link type="info" size="small" @click="viewRefs(row)">引用</el-button>
          <el-button link type="danger" size="small" @click="handleDelete(row)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <MatrixEditorDialog
      v-model="editorVisible"
      :matrix-id="editingId"
      :clone-id="cloningId"
      @saved="loadList"
    />

    <el-dialog v-model="refVisible" :fullscreen="refFullscreen" width="660px" append-to-body>
      <template #header>
        <div class="flex items-center justify-between pr-6">
          <span class="text-base font-semibold text-slate-800">矩阵引用影响面：{{ refMatrixName }}</span>
          <WindowZoomToggle v-model="refFullscreen" />
        </div>
      </template>
      <div v-loading="refLoading">
        <el-empty v-if="!refList.length" description="暂无流程引用该矩阵，可安全修改或删除" :image-size="60" />
        <div v-else class="space-y-3">
          <div v-for="proc in refList" :key="proc.processId" class="rounded-lg border border-slate-200 p-3.5">
            <div class="flex items-center justify-between">
              <span class="font-medium text-slate-800">{{ proc.processName }} ({{ proc.processKey }})</span>
              <el-tag size="small" :type="proc.processState === 1 ? 'success' : 'info'">
                {{ proc.processState === 1 ? '已发布' : '草稿/停用' }}
              </el-tag>
            </div>
            <div class="mt-2.5 flex flex-wrap gap-2">
              <el-tag v-for="n in proc.nodes" :key="n.nodeKey" size="small" type="warning" effect="plain">
                节点：{{ n.nodeName }} {{ n.targetOutputKey ? `[列: ${n.targetOutputKey}]` : '' }}
              </el-tag>
            </div>
          </div>
        </div>
      </div>
    </el-dialog>
  </el-drawer>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import { defHttp } from '@/config/axios/defHttpCompat';
import MatrixEditorDialog from './MatrixEditorDialog.vue';
import WindowZoomToggle from './WindowZoomToggle.vue';

const props = defineProps<{ modelValue: boolean }>();
defineEmits(['update:modelValue']);

const isFullscreen = ref(false);
const refFullscreen = ref(false);
const loading = ref(false);
const keyword = ref('');
const matrixList = ref<any[]>([]);
const editorVisible = ref(false);
const editingId = ref<number | undefined>(undefined);
const cloningId = ref<number | undefined>(undefined);

const refVisible = ref(false);
const refLoading = ref(false);
const refMatrixName = ref('');
const refList = ref<any[]>([]);

const DIM_NAME_MAP: Record<string, string> = {
  startDeptId: '发起人部门',
  deptId: '部门ID',
  startUserId: '发起人',
  amount: '金额区间',
  bizType: '业务类型',
};

const parseJsonArray = (raw?: string) => {
  if (!raw) return [];
  try {
    const arr = JSON.parse(raw);
    return Array.isArray(arr) ? arr : [];
  } catch {
    return [];
  }
};

const loadList = async () => {
  loading.value = true;
  try {
    matrixList.value = (await defHttp.get({ url: '/bpm/matrix/list', params: keyword.value ? { keyword: keyword.value } : {} })) || [];
  } finally {
    loading.value = false;
  }
};

const toggleStatus = async (row: any, enabled: boolean) => {
  const status = enabled ? 0 : 1;
  await defHttp.post({ url: `/bpm/matrix/status/${row.id}`, params: { status } });
  row.status = status;
  ElMessage.success(enabled ? '矩阵已启用' : '矩阵已停用（运行时将自动降级至兜底审批人）');
};

const viewRefs = async (row: any) => {
  refMatrixName.value = `${row.matrixName} (${row.matrixCode})`;
  refVisible.value = true;
  refLoading.value = true;
  try {
    refList.value = (await defHttp.get({ url: '/bpm/matrix/references', params: { matrixCode: row.matrixCode } })) || [];
  } finally {
    refLoading.value = false;
  }
};

const openCreate = () => {
  editingId.value = undefined;
  cloningId.value = undefined;
  editorVisible.value = true;
};

const openEdit = (id: number) => {
  editingId.value = id;
  cloningId.value = undefined;
  editorVisible.value = true;
};

const openClone = (id: number) => {
  editingId.value = undefined;
  cloningId.value = id;
  editorVisible.value = true;
};

const handleDelete = async (row: any) => {
  await ElMessageBox.confirm(`确认删除审批矩阵「${row.matrixName}」吗？建议先点击「引用」确认无流程依赖。`, '删除确认', { type: 'warning' });
  await defHttp.delete({ url: `/bpm/matrix/delete/${row.id}` });
  ElMessage.success('删除成功');
  loadList();
};

watch(() => props.modelValue, (v) => {
  if (v) loadList();
});
</script>
