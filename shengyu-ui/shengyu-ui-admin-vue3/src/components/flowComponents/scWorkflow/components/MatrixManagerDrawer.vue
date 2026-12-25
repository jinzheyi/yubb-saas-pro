<template>
  <el-drawer
    :model-value="modelValue"
    :size="isFullscreen ? '100%' : '960px'"
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-4">
        <span class="text-base font-semibold text-slate-800">{{ $t('bpm.k0397') }}</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <div class="mb-4 flex items-center justify-between gap-3">
      <el-input v-model="keyword" :placeholder="$t('bpm.k0713')" clearable style="width: 280px" @keyup.enter="loadList" />
      <div class="flex items-center gap-2">
        <el-button @click="loadList">{{ $t('bpm.k0233') }}</el-button>
        <el-button type="primary" @click="openCreate">{{ $t('bpm.k0005') }}</el-button>
      </div>
    </div>

    <el-alert
      type="info"
      :closable="false"
      show-icon
      class="mb-4"
      :title="$t('bpm.k0485')"
    />

    <el-table v-loading="loading" :data="matrixList" border stripe>
      <el-table-column prop="matrixName" :label="$t('bpm.k0995')" min-width="150" />
      <el-table-column prop="matrixCode" :label="$t('bpm.k0996')" min-width="140" />
      <el-table-column :label="$t('bpm.k0837')" min-width="170">
        <template #default="{ row }">
          <el-tag v-for="d in parseJsonArray(row.dimensionsJson)" :key="d" size="small" class="mr-1 mb-1">
            {{ DIM_NAME_MAP[d] || d }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k1344')" min-width="160">
        <template #default="{ row }">
          <template v-if="parseJsonArray(row.outputsJson).length > 0">
            <el-tag v-for="o in parseJsonArray(row.outputsJson)" :key="o.key" type="success" size="small" class="mr-1 mb-1">
              {{ o.label || o.key }}
            </el-tag>
          </template>
          <el-tag v-else type="info" size="small">{{ $t('bpm.k1467') }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k0963')" width="90" align="center">
        <template #default="{ row }">
          <el-switch
            :model-value="(row.status ?? 0) === 0"
            inline-prompt
            :active-text="$t('bpm.k0346')"
            :inactive-text="$t('bpm.k0150')"
            @change="(val) => toggleStatus(row, val)"
          />
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k0723')" width="360" fixed="right">
        <template #default="{ row }">
          <el-button link type="primary" size="small" @click="openEdit(row.id)">{{ $t('bpm.k0094') }}</el-button>
          <el-button link type="success" size="small" @click="openClone(row.id)">{{ $t('bpm.k0167') }}</el-button>
          <el-button link type="info" size="small" @click="viewRefs(row)">{{ $t('bpm.k0566') }}</el-button>
          <el-button link type="warning" size="small" @click="openVersions(row)">{{ $t('bpm.k0960') }}</el-button>
          <el-button link type="warning" size="small" @click="openHitLogs(row)">{{ $t('bpm.k0353') }}</el-button>
          <el-button link type="danger" size="small" @click="handleDelete(row)">{{ $t('bpm.k0223') }}</el-button>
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
        <el-empty v-if="!refList.length" :description="$t('bpm.k0799')" :image-size="60" />
        <div v-else class="space-y-3">
          <div v-for="proc in refList" :key="proc.processId" class="rounded-lg border border-slate-200 p-3.5">
            <div class="flex items-center justify-between">
              <span class="font-medium text-slate-800">{{ proc.processName }} ({{ proc.processKey }})</span>
              <el-tag size="small" :type="proc.processState === 1 ? 'success' : 'info'">
                {{ proc.processState === 1 ? $t('bpm.k0512') : $t('bpm.k1112') }}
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

    <el-dialog v-model="versionVisible" width="760px" append-to-body :title="`版本历史：${versionMatrixName}`">
      <el-table v-loading="versionLoading" :data="versionList" border stripe max-height="380">
        <el-table-column prop="versionNo" :label="$t('bpm.k0960')" width="70" align="center" />
        <el-table-column prop="changeSummary" :label="$t('bpm.k0302')" min-width="200" show-overflow-tooltip />
        <el-table-column prop="creatorName" :label="$t('bpm.k0724')" width="110" />
        <el-table-column prop="createTime" :label="$t('bpm.k0773')" width="170" />
        <el-table-column :label="$t('bpm.k0723')" width="130" align="center">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="viewVersion(row)">{{ $t('bpm.k0847') }}</el-button>
            <el-button link type="warning" size="small" @click="rollbackVersion(row)">{{ $t('bpm.k0359') }}</el-button>
          </template>
        </el-table-column>
      </el-table>
      <el-alert
        v-if="versionPreview"
        class="mt-3"
        type="info"
        :closable="true"
        :title="`版本 v${versionPreview.versionNo} 快照（${(versionPreview.snapshot?.rows || []).length} 条规则行）`"
        @close="versionPreview = null"
      />
      <el-empty v-if="!versionLoading && !versionList.length" :description="$t('bpm.k0785')" :image-size="50" />
    </el-dialog>

    <el-dialog v-model="hitVisible" width="900px" append-to-body :title="`命中日志：${hitMatrixName || $t('bpm.k0186')}`">
      <div class="mb-3 flex items-center justify-between">
        <span class="text-xs text-slate-500">{{ $t('bpm.k1159') }}</span>
        <el-button size="small" @click="loadHitLogs">{{ $t('bpm.k0233') }}</el-button>
      </div>
      <el-table v-loading="hitLoading" :data="hitList" border stripe max-height="440" size="small">
        <el-table-column prop="createTime" :label="$t('bpm.k0773')" width="160" />
        <el-table-column prop="matrixCode" :label="$t('bpm.k0994')" width="130" show-overflow-tooltip />
        <el-table-column prop="targetOutputKey" :label="$t('bpm.k1060')" width="100" show-overflow-tooltip />
        <el-table-column :label="$t('bpm.k1059')" width="80" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="row.matched === 1 ? 'success' : 'warning'">{{ row.matched === 1 ? $t('bpm.k0352') : $t('bpm.k0818') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="rowPriority" :label="$t('bpm.k1117')" width="82" align="center" />
        <el-table-column prop="actorIds" :label="$t('bpm.k0448')" min-width="110" show-overflow-tooltip />
        <el-table-column prop="durationMs" :label="$t('bpm.k1078')" width="80" align="center" />
        <el-table-column prop="errorMsg" :label="$t('bpm.k1185')" min-width="160" show-overflow-tooltip />
      </el-table>
      <el-empty v-if="!hitLoading && !hitList.length" :description="$t('bpm.k0790')" :image-size="50" />
    </el-dialog>
  </el-drawer>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import { defHttp } from '@/config/axios/defHttpCompat';
import MatrixEditorDialog from './MatrixEditorDialog.vue';
import WindowZoomToggle from './WindowZoomToggle.vue';
import { bt } from '@/utils/bpmI18n'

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

const versionVisible = ref(false);
const versionLoading = ref(false);
const versionMatrixName = ref('');
const versionMatrixId = ref<number | undefined>(undefined);
const versionList = ref<any[]>([]);
const versionPreview = ref<any>(null);

const hitVisible = ref(false);
const hitLoading = ref(false);
const hitMatrixName = ref('');
const hitMatrixCode = ref('');
const hitList = ref<any[]>([]);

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

const openVersions = async (row: any) => {
  versionMatrixId.value = row.id;
  versionMatrixName.value = `${row.matrixName} (${row.matrixCode})`;
  versionPreview.value = null;
  versionVisible.value = true;
  versionLoading.value = true;
  try {
    versionList.value = (await defHttp.get({ url: '/bpm/matrix/versions', params: { matrixId: row.id } })) || [];
  } finally {
    versionLoading.value = false;
  }
};

const viewVersion = async (row: any) => {
  versionPreview.value = await defHttp.get({ url: `/bpm/matrix/version/${row.id}` });
};

const rollbackVersion = async (row: any) => {
  await ElMessageBox.confirm(
    `确认将矩阵回滚到版本 v${row.versionNo} 吗？回滚会生成一个新版本，历史版本不会丢失。`,
    '回滚确认',
    { type: 'warning' }
  );
  await defHttp.post({ url: `/bpm/matrix/rollback/${row.id}` });
  ElMessage.success(bt('bpm.k0516'));
  if (versionMatrixId.value) {
    versionList.value = (await defHttp.get({ url: '/bpm/matrix/versions', params: { matrixId: versionMatrixId.value } })) || [];
  }
  loadList();
};

const loadHitLogs = async () => {
  hitLoading.value = true;
  try {
    hitList.value = (await defHttp.get({
      url: '/bpm/matrix/hit-logs',
      params: { matrixCode: hitMatrixCode.value || undefined, limit: 100 },
    })) || [];
  } finally {
    hitLoading.value = false;
  }
};

const openHitLogs = async (row: any) => {
  hitMatrixCode.value = row.matrixCode;
  hitMatrixName.value = `${row.matrixName} (${row.matrixCode})`;
  hitVisible.value = true;
  await loadHitLogs();
};

const handleDelete = async (row: any) => {
  await ElMessageBox.confirm(`确认删除审批矩阵「${row.matrixName}」吗？建议先点击「引用」确认无流程依赖。`, bt('bpm.k0231'), { type: 'warning' });
  await defHttp.delete({ url: `/bpm/matrix/delete/${row.id}` });
  ElMessage.success(bt('bpm.k0226'));
  loadList();
};

watch(() => props.modelValue, (v) => {
  if (v) loadList();
});
</script>
