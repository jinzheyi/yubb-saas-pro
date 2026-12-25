<template>
  <el-dialog
    :model-value="modelValue"
    :fullscreen="isFullscreen"
    width="1160px"
    top="4vh"
    append-to-body
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-semibold text-slate-800">{{ editorForm.id ? $t('bpm.k1069') : $t('bpm.k0763') }}</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <div class="space-y-4">
      <!-- ① 基础信息与维度配置 -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-4">
        <div class="mb-3 text-[13px] font-semibold text-slate-800">{{ $t('bpm.k0376') }}</div>
        <el-form label-position="top" :model="editorForm">
          <div class="grid grid-cols-3 gap-4">
            <el-form-item required>
              <template #label><span>{{ $t('bpm.k0996') }}</span></template>
              <CodeField
                v-model="editorForm.matrixCode"
                :allow-custom="!editorForm.id"
                :readonly="!!editorForm.id"
                :disabled="!!editorForm.id"
                auto-prefix="matrix"
                :help="CODE_FIELD_HELP.matrixCode"
              />
            </el-form-item>
            <el-form-item :label="$t('bpm.k0995')" required>
              <el-input v-model="editorForm.matrixName" :placeholder="$t('bpm.k0416')" />
            </el-form-item>
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k0351') }}</span>
                  <FieldHelpTip :content="$t('bpm.k0151')" />
                </span>
              </template>
              <el-switch v-model="editorForm.status" :active-value="0" :inactive-value="1" :active-text="$t('bpm.k0346')" :inactive-text="$t('bpm.k0150')" />
            </el-form-item>
          </div>

          <div class="grid grid-cols-2 gap-4 mt-1">
            <el-form-item class="!mb-0">
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k0834') }}</span>
                  <FieldHelpTip :content="$t('bpm.k0204')" />
                </span>
              </template>
              <el-select
                v-model="editorForm.dimensions"
                multiple
                filterable
                :placeholder="$t('bpm.k1391')"
                style="width: 100%"
              >
                <el-option v-for="opt in dimensionOptions" :key="opt.key" :label="opt.label" :value="opt.key">
                  <div class="flex items-center justify-between gap-3">
                    <span>{{ opt.label }}</span>
                    <span class="text-xs text-slate-400">{{ opt.key }}</span>
                  </div>
                </el-option>
              </el-select>
            </el-form-item>

            <el-form-item class="!mb-0">
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k1060') }}</span>
                  <FieldHelpTip :content="$t('bpm.k0486')" />
                </span>
              </template>
              <div class="flex flex-wrap items-center gap-2">
                <el-tag
                  v-for="(col, idx) in editorForm.outputs"
                  :key="col.key"
                  :closable="editorForm.outputs.length > 1"
                  type="success"
                  @close="removeOutputCol(idx)"
                >
                  {{ col.label }}
                </el-tag>
                <el-popover placement="bottom" :width="280" trigger="click">
                  <template #reference>
                    <el-button size="small" type="primary" plain>{{ $t('bpm.k0004') }}</el-button>
                  </template>
                  <div class="space-y-2.5 p-1">
                    <el-input v-model="newOutputCol.label" :placeholder="$t('bpm.k0220')" size="small" maxlength="20" @keyup.enter="addOutputCol" />
                    <div class="text-xs leading-5 text-slate-400">{{ CODE_FIELD_HELP.outputColKey }}</div>
                    <el-button type="primary" size="small" class="w-full" @click="addOutputCol">{{ $t('bpm.k1014') }}</el-button>
                  </div>
                </el-popover>
              </div>
            </el-form-item>
          </div>
        </el-form>
      </div>

      <!-- ② 二维矩阵表格区 -->
      <div class="rounded-lg border border-slate-200 bg-white p-4">
        <div class="mb-3 flex items-center justify-between">
          <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
            <span>{{ $t('bpm.k0093') }}</span>
            <FieldHelpTip :content="$t('bpm.k1416')" />
          </div>
          <el-button type="primary" plain size="small" @click="addEditorRow">{{ $t('bpm.k0007') }}</el-button>
        </div>

        <el-alert
          v-if="healthWarnings.length > 0"
          type="warning"
          :closable="false"
          show-icon
          class="mb-3"
          :title="healthWarnings[0]"
        />

        <el-table :data="editorForm.rows" border stripe :max-height="isFullscreen ? 'calc(100vh - 440px)' : 380" class="w-full">
          <el-table-column :label="$t('bpm.k0118')" width="128" align="center" fixed="left">
            <template #default="{ row, $index }">
              <div class="flex items-center justify-center gap-1">
                <el-input-number v-model="row.priority" :min="1" :max="9999" :controls="false" size="small" style="width: 54px" />
                <el-button link size="small" :disabled="$index === 0" @click="moveRow($index, -1)">↑</el-button>
                <el-button link size="small" :disabled="$index === editorForm.rows.length - 1" @click="moveRow($index, 1)">↓</el-button>
              </div>
            </template>
          </el-table-column>

          <!-- 动态条件列 -->
          <el-table-column
            v-for="dim in editorForm.dimensions"
            :key="'dim-' + dim"
            :label="`${$t('bpm.condTagPrefix')} ${getDimLabel(dim)}`"
            :min-width="getDimType(dim) === 'number_range' ? 290 : getDimType(dim) === 'dept' ? 260 : 240"
          >
            <template #default="{ row }">
              <!-- 部门维度：支持含下级 -->
              <div v-if="getDimType(dim) === 'dept'" class="flex items-center gap-2 py-1">
                <el-select
                  :model-value="getCondVal(row.conditions, dim)"
                  filterable
                  clearable
                  :placeholder="$t('bpm.k0073')"
                  size="small"
                  style="flex: 1; min-width: 130px"
                  @update:model-value="(v) => setDeptCond(row.conditions, dim, v, getDeptIncludeChildren(row.conditions, dim))"
                >
                  <el-option v-for="d in treeDeptOptions" :key="d.id" :label="d.treeLabel" :value="String(d.id)" />
                </el-select>
                <el-tooltip :content="$t('bpm.k0251')">
                  <el-checkbox
                    :model-value="getDeptIncludeChildren(row.conditions, dim)"
                    size="small"
                    @update:model-value="(chk) => setDeptCond(row.conditions, dim, getCondVal(row.conditions, dim), Boolean(chk))"
                  >{{ $t('bpm.k0345') }}</el-checkbox>
                </el-tooltip>
              </div>

              <!-- 人员维度 -->
              <div v-else-if="getDimType(dim) === 'user'" class="py-1">
                <el-select
                  :model-value="getCondVal(row.conditions, dim)"
                  filterable
                  clearable
                  :placeholder="$t('bpm.k0071')"
                  size="small"
                  class="w-full"
                  @update:model-value="(v) => setSimpleCond(row.conditions, dim, 'eq', v)"
                >
                  <el-option v-for="u in userOptions" :key="u.id" :label="u.nickname" :value="String(u.id)" />
                </el-select>
              </div>

              <!-- 数值区间维度：支持开闭符号 -->
              <div v-else-if="getDimType(dim) === 'number_range'" class="flex items-center gap-1.5 py-1">
                <el-select
                  :model-value="getRangeField(row.conditions, dim, 'minOp', 'gte')"
                  size="small"
                  style="width: 62px"
                  @update:model-value="(v) => setRangeField(row.conditions, dim, 'minOp', v)"
                >
                  <el-option label=">=" value="gte" />
                  <el-option label=">" value="gt" />
                </el-select>
                <el-input
                  :model-value="getRangeField(row.conditions, dim, 'min', '')"
                  :placeholder="$t('bpm.k0059')"
                  size="small"
                  style="flex: 1; min-width: 62px"
                  @update:model-value="(v) => setRangeField(row.conditions, dim, 'min', v)"
                />
                <span class="text-slate-400">~</span>
                <el-select
                  :model-value="getRangeField(row.conditions, dim, 'maxOp', 'lte')"
                  size="small"
                  style="width: 62px"
                  @update:model-value="(v) => setRangeField(row.conditions, dim, 'maxOp', v)"
                >
                  <el-option label="<=" value="lte" />
                  <el-option label="<" value="lt" />
                </el-select>
                <el-input
                  :model-value="getRangeField(row.conditions, dim, 'max', '')"
                  :placeholder="$t('bpm.k0054')"
                  size="small"
                  style="flex: 1; min-width: 62px"
                  @update:model-value="(v) => setRangeField(row.conditions, dim, 'max', v)"
                />
              </div>

              <!-- 通用文本维度：支持 = / != / IN / 包含 -->
              <div v-else class="flex items-center gap-1.5 py-1">
                <el-select
                  :model-value="getCondOp(row.conditions, dim)"
                  size="small"
                  style="width: 82px"
                  @update:model-value="(op) => setSimpleCond(row.conditions, dim, op, getCondVal(row.conditions, dim))"
                >
                  <el-option :label="$t('bpm.k1027')" value="eq" />
                  <el-option :label="$t('bpm.k0065')" value="ne" />
                  <el-option :label="$t('bpm.k0253')" value="in" />
                  <el-option :label="$t('bpm.k0867')" value="like" />
                </el-select>
                <el-input
                  :model-value="getCondVal(row.conditions, dim)"
                  :placeholder="getCondOp(row.conditions, dim) === 'in' ? '多个用逗号分隔' : '留空不限'"
                  size="small"
                  style="flex: 1"
                  @update:model-value="(v) => setSimpleCond(row.conditions, dim, getCondOp(row.conditions, dim), v)"
                />
              </div>
            </template>
          </el-table-column>

          <!-- 动态多结果列 -->
          <el-table-column v-for="col in editorForm.outputs" :key="'out-' + col.key" :label="`${$t('bpm.resultTagPrefix')} ${col.label}`" min-width="240">
            <template #default="{ row }">
              <div class="py-1">
                <el-select
                  v-model="row.outputs[col.key]"
                  multiple
                  filterable
                  collapse-tags
                  collapse-tags-tooltip
                  :placeholder="$t('bpm.k1380')"
                  size="small"
                  class="w-full"
                >
                  <el-option-group :label="$t('bpm.k0250')">
                    <el-option :label="$t('bpm.k0280')" value="dynamic:start_dept_leader" />
                    <el-option :label="$t('bpm.k0273')" value="dynamic:start_dept_parent_leader" />
                  </el-option-group>
                  <el-option-group :label="$t('bpm.k0669')">
                    <el-option v-for="u in userOptions" :key="'u-' + u.id" :label="u.nickname" :value="String(u.id)" />
                  </el-option-group>
                  <el-option-group :label="$t('bpm.k0671')">
                    <el-option v-for="r in roleOptions" :key="'r-' + r.id" :label="`[角色] ${r.name}`" :value="`role:${r.id}`" />
                  </el-option-group>
                  <el-option-group :label="$t('bpm.k0672')">
                    <el-option v-for="d in treeDeptOptions" :key="'dl-' + d.id" :label="`[部门负责人] ${d.name}`" :value="`dept_leader:${d.id}`" />
                  </el-option-group>
                </el-select>
              </div>
            </template>
          </el-table-column>

          <el-table-column :label="$t('bpm.k0723')" width="176" align="center" fixed="right">
            <template #default="{ row, $index }">
              <el-button link type="warning" size="small" @click="openOrDialog(row, $index)">
                {{ $t('bpm.orGroup') }}{{ (row.conditions?._or || []).length ? `(${(row.conditions._or || []).length})` : '' }}
              </el-button>
              <el-button link type="primary" size="small" @click="duplicateRow($index)">{{ $t('bpm.k0385') }}</el-button>
              <el-button link type="danger" size="small" @click="editorForm.rows.splice($index, 1)">{{ $t('bpm.k0223') }}</el-button>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <!-- ③ 规则试算（已保存矩阵支持试算） -->
      <div v-if="editorForm.id && editorForm.dimensions.length > 0" class="rounded-lg border border-indigo-100 bg-indigo-50/40 p-4 space-y-3">
        <div class="flex items-center justify-between">
          <div class="flex items-center gap-1.5 text-[13px] font-semibold text-indigo-900">
            <span>{{ $t('bpm.k1138') }}</span>
            <FieldHelpTip :content="$t('bpm.k1342')" />
          </div>
          <el-select v-model="simOutputKey" size="small" :placeholder="$t('bpm.k1169')" style="width: 200px">
            <el-option v-for="col in editorForm.outputs" :key="col.key" :label="`结果列：${col.label}`" :value="col.key" />
          </el-select>
        </div>
        <div class="grid grid-cols-3 gap-3">
          <div v-for="dim in editorForm.dimensions" :key="dim" class="flex items-center gap-2">
            <span class="text-[12px] text-slate-600 w-28 truncate" :title="getDimLabel(dim)">{{ getDimLabel(dim) }}</span>
            <el-select v-if="getDimType(dim) === 'dept'" v-model="simVars[dim]" filterable clearable :placeholder="$t('bpm.k0921')" size="small" style="flex: 1">
              <el-option v-for="d in deptOptions" :key="d.id" :label="d.name" :value="String(d.id)" />
            </el-select>
            <el-select v-else-if="getDimType(dim) === 'user'" v-model="simVars[dim]" filterable clearable :placeholder="$t('bpm.k0919')" size="small" style="flex: 1">
              <el-option v-for="u in userOptions" :key="u.id" :label="u.nickname" :value="String(u.id)" />
            </el-select>
            <el-input v-else v-model="simVars[dim]" :placeholder="$t('bpm.k0920')" size="small" style="flex: 1" />
          </div>
        </div>
        <div class="flex items-center justify-between pt-1">
          <el-button type="primary" plain size="small" :loading="simulating" @click="runSimulate">{{ $t('bpm.k1168') }}</el-button>
          <div v-if="simResult" class="text-[12px]">
            <el-tag v-if="simResult.matched" type="success" size="small">
              命中第 {{ simResult.matchedRowIndex }} 行 (优先级 #{{ simResult.matchedPriority }}) → {{ (simResult.actors || []).map((a: any) => a.name).join('、') || $t('bpm.k1024') }}
            </el-tag>
            <el-tag v-else type="warning" size="small">{{ $t('bpm.k0819') }}</el-tag>
          </div>
        </div>
      </div>
    </div>

    <el-dialog v-model="orDialogVisible" :title="$t('bpm.k0627')" width="700px" append-to-body>
      <el-alert
        type="info"
        :closable="false"
        show-icon
        class="mb-3"
        :title="$t('bpm.k1140')"
      />
      <div v-for="(group, gi) in orGroups" :key="gi" class="mb-3 rounded border border-slate-200 p-3">
        <div class="mb-2 flex items-center justify-between">
          <span class="text-[13px] font-medium text-slate-700">或条件组 {{ gi + 1 }}</span>
          <el-button link type="danger" size="small" @click="orGroups.splice(gi, 1)">{{ $t('bpm.k0232') }}</el-button>
        </div>
        <div v-for="(cond, ci) in group" :key="ci" class="mb-2 flex items-center gap-2">
          <el-select v-model="cond.field" :placeholder="$t('bpm.k0834')" size="small" style="width: 150px">
            <el-option v-for="dim in editorForm.dimensions" :key="dim" :label="getDimLabel(dim)" :value="dim" />
          </el-select>
          <el-select v-model="cond.op" size="small" style="width: 108px">
            <el-option :label="$t('bpm.k1027')" value="eq" />
            <el-option :label="$t('bpm.k0065')" value="ne" />
            <el-option :label="$t('bpm.k0253')" value="in" />
            <el-option :label="$t('bpm.k0400')" value="gte" />
            <el-option :label="$t('bpm.k0398')" value="gt" />
            <el-option :label="$t('bpm.k0494')" value="lte" />
            <el-option :label="$t('bpm.k0492')" value="lt" />
            <el-option :label="$t('bpm.k0252')" value="contains" />
          </el-select>
          <el-input v-model="cond.value" :placeholder="$t('bpm.k0149')" size="small" style="flex: 1" />
          <el-button link type="danger" size="small" @click="group.splice(ci, 1)">{{ $t('bpm.k0222') }}</el-button>
        </div>
        <el-button link type="primary" size="small" @click="group.push({ field: '', op: 'eq', value: '' })">
          {{ $t('bpm.k0008') }}
        </el-button>
      </div>
      <el-button type="primary" plain size="small" @click="orGroups.push([{ field: '', op: 'eq', value: '' }])">
        {{ $t('bpm.k0006') }}
      </el-button>
      <template #footer>
        <el-button @click="orDialogVisible = false">{{ $t('bpm.k0293') }}</el-button>
        <el-button type="primary" @click="applyOrGroups">{{ $t('bpm.k0999') }}</el-button>
      </template>
    </el-dialog>
    <template #footer>
      <el-button @click="$emit('update:modelValue', false)">{{ $t('bpm.k0293') }}</el-button>
      <el-button type="primary" :loading="saving" @click="saveEditor">{{ $t('bpm.k0138') }}</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { ElMessage } from 'element-plus';
import { defHttp } from '@/config/axios/defHttpCompat';
import { getSimpleUserList } from '@/api/system/user';
import { getSimpleDeptList } from '@/api/system/dept';
import { getSimpleRoleList } from '@/api/system/role';
import FieldHelpTip from './FieldHelpTip.vue';
import WindowZoomToggle from './WindowZoomToggle.vue';
import CodeField from './CodeField.vue';
import { CODE_FIELD_HELP, deriveCodeFromName, generateCode } from '../utils/codeField.js';
import { bt } from '@/utils/bpmI18n'

const props = defineProps<{
  modelValue: boolean;
  matrixId?: number;
  cloneId?: number;
  formFields?: Array<{ key: string; label: string }>;
}>();

const emit = defineEmits(['update:modelValue', 'saved']);

const isFullscreen = ref(false);
const userOptions = ref<any[]>([]);
const deptOptions = ref<any[]>([]);
const roleOptions = ref<any[]>([]);
const saving = ref(false);
const simulating = ref(false);
const simVars = reactive<Record<string, any>>({});
const simOutputKey = ref('');
const simResult = ref<any>(null);
const newOutputCol = reactive({ key: '', label: '' });
const orDialogVisible = ref(false);
const orRowIndex = ref(-1);
const orGroups = ref<Array<Array<{ field: string; op: string; value: string }>>>([]);

const openOrDialog = (row: any, index: number) => {
  orRowIndex.value = index;
  const raw = row?.conditions?._or;
  const groups: Array<Array<{ field: string; op: string; value: string }>> = [];
  if (Array.isArray(raw)) {
    raw.forEach((g: any) => {
      if (!g || typeof g !== 'object') return;
      const conds: Array<{ field: string; op: string; value: string }> = [];
      Object.entries(g).forEach(([field, spec]: [string, any]) => {
        if (spec && typeof spec === 'object' && !Array.isArray(spec)) {
          conds.push({ field, op: spec.op || 'eq', value: spec.value != null ? String(spec.value) : '' });
        } else {
          conds.push({ field, op: 'eq', value: spec != null ? String(spec) : '' });
        }
      });
      groups.push(conds);
    });
  }
  orGroups.value = groups.length ? groups : [];
  orDialogVisible.value = true;
};

const applyOrGroups = () => {
  const target = editorForm.rows[orRowIndex.value];
  if (!target) {
    orDialogVisible.value = false;
    return;
  }
  const built: Array<Record<string, any>> = [];
  orGroups.value.forEach((group) => {
    const map: Record<string, any> = {};
    group.forEach((cond) => {
      if (!cond.field || String(cond.value ?? '').trim() === '') return;
      map[cond.field] = cond.op && cond.op !== 'eq'
        ? { op: cond.op, value: String(cond.value).trim() }
        : String(cond.value).trim();
    });
    if (Object.keys(map).length) built.push(map);
  });
  if (built.length) {
    target.conditions = { ...(target.conditions || {}), _or: built };
  } else if (target.conditions) {
    const next = { ...target.conditions };
    delete next._or;
    target.conditions = next;
  }
  orDialogVisible.value = false;
};

const ENTERPRISE_PRESETS = [
  { key: 'startDeptId', label: bt('bpm.k0279'), type: 'dept' },
  { key: 'startUserId', label: bt('bpm.k0270'), type: 'user' },
  { key: 'amount', label: bt('bpm.k1440'), type: 'number_range' },
  { key: 'bizType', label: bt('bpm.k0077'), type: 'text' },
];

const dimensionOptions = computed(() => {
  const map = new Map<string, { key: string; label: string; type: string }>();
  (props.formFields || []).forEach((f) => {
    if (f?.key) map.set(f.key, { key: f.key, label: f.label || f.key, type: 'text' });
  });
  ENTERPRISE_PRESETS.forEach((p) => {
    if (!map.has(p.key)) map.set(p.key, p);
  });
  return Array.from(map.values());
});

// 树形缩进部门列表，方便运维区分父子部门层级
const treeDeptOptions = computed(() => {
  const list = deptOptions.value || [];
  const byParent = new Map<string, any[]>();
  list.forEach((d: any) => {
    const pid = String(d.parentId ?? 0);
    if (!byParent.has(pid)) byParent.set(pid, []);
    byParent.get(pid)!.push(d);
  });
  const result: any[] = [];
  const visited = new Set<string>();
  const walk = (pid: string, depth: number) => {
    const children = byParent.get(pid) || [];
    children.forEach((d: any) => {
      const idStr = String(d.id);
      if (visited.has(idStr)) return;
      visited.add(idStr);
      const prefix = depth > 0 ? `${'│  '.repeat(depth - 1)}├─ ` : '';
      result.push({ ...d, treeLabel: `${prefix}${d.name}` });
      walk(idStr, depth + 1);
    });
  };
  walk('0', 0);
  list.forEach((d: any) => {
    if (!visited.has(String(d.id))) {
      result.push({ ...d, treeLabel: d.name });
    }
  });
  return result;
});

// 智能规则体检：检测全空兜底行排在精确规则前、或数值区间下限大于上限
const healthWarnings = computed(() => {
  const warnings: string[] = [];
  const rows = editorForm.rows || [];
  const dims = editorForm.dimensions || [];
  if (rows.length > 1 && dims.length > 0) {
    for (let i = 0; i < rows.length - 1; i++) {
      const conds = rows[i].conditions || {};
      const allEmpty = dims.every((d) => {
        const v = conds[d];
        if (v == null || v === '') return true;
        if (typeof v === 'object') return !v.value && !v.min && !v.max;
        return false;
      });
      if (allEmpty) {
        warnings.push(`规则体检提示：第 ${i + 1} 行为「全空兜底规则」，建议下移至最后一行，否则后续精确规则将永远不会被命中！`);
        break;
      }
    }
  }
  rows.forEach((r, idx) => {
    dims.forEach((d) => {
      const v = r.conditions?.[d];
      if (v && typeof v === 'object' && v.op === 'range' && v.min !== '' && v.max !== '' && Number(v.min) > Number(v.max)) {
        warnings.push(`第 ${idx + 1} 行的「${getDimLabel(d)}」区间下限 (${v.min}) 大于上限 (${v.max})，请修正！`);
      }
    });
  });
  return warnings;
});

const getDimLabel = (dim: string) => {
  const found = dimensionOptions.value.find((d) => d.key === dim);
  return found ? `${found.label} (${found.key})` : dim;
};

const getDimType = (dim: string) => {
  const found = dimensionOptions.value.find((d) => d.key === dim);
  if (found?.type && found.type !== 'text') return found.type;
  if (dim === 'deptId' || dim === 'startDeptId') return 'dept';
  if (dim === 'startUserId') return 'user';
  if (dim === 'amount') return 'number_range';
  return 'text';
};

// 条件读写辅助（兼容旧版平铺格式与新版操作符格式）
const getCondOp = (conditions: Record<string, any>, dim: string) => {
  const v = conditions[dim];
  if (v && typeof v === 'object' && v.op) return v.op;
  return 'eq';
};
const getCondVal = (conditions: Record<string, any>, dim: string) => {
  const v = conditions[dim];
  if (v == null) return '';
  if (typeof v === 'object') return v.value ?? '';
  return String(v);
};
const setSimpleCond = (conditions: Record<string, any>, dim: string, op: string, val: string) => {
  if (!val) {
    delete conditions[dim];
  } else if (op === 'eq') {
    conditions[dim] = val;
  } else {
    conditions[dim] = { op, value: val };
  }
};

const getDeptIncludeChildren = (conditions: Record<string, any>, dim: string) => {
  const v = conditions[dim];
  if (v && typeof v === 'object' && v.op === 'dept_tree') {
    return v.includeChildren !== false;
  }
  return false;
};
const setDeptCond = (conditions: Record<string, any>, dim: string, val: string, includeChildren: boolean) => {
  const cleanVal = val ? String(val) : '';
  if (!cleanVal && !includeChildren) {
    delete conditions[dim];
  } else if (includeChildren) {
    conditions[dim] = { op: 'dept_tree', value: cleanVal, includeChildren: true };
  } else {
    conditions[dim] = cleanVal;
  }
};

const getRangeField = (conditions: Record<string, any>, dim: string, field: string, fallback: string) => {
  const v = conditions[dim];
  if (v && typeof v === 'object') return v[field] ?? fallback;
  return fallback;
};
const setRangeField = (conditions: Record<string, any>, dim: string, field: string, val: string) => {
  const cur = conditions[dim] && typeof conditions[dim] === 'object' ? { op: 'range', ...conditions[dim] } : { op: 'range', minOp: 'gte', maxOp: 'lte', min: '', max: '' };
  cur[field] = val;
  const minEmpty = cur.min === '' || cur.min === null || cur.min === undefined;
  const maxEmpty = cur.max === '' || cur.max === null || cur.max === undefined;
  if (minEmpty && maxEmpty && (field === 'min' || field === 'max')) {
    delete conditions[dim];
  } else {
    conditions[dim] = cur;
  }
};

const editorForm = reactive<{
  id?: number;
  matrixCode: string;
  matrixName: string;
  status: number;
  dimensions: string[];
  outputs: Array<{ key: string; label: string }>;
  rows: Array<{ priority: number; conditions: Record<string, any>; actorIds: string[]; outputs: Record<string, string[]> }>;
}>({
  matrixCode: '',
  matrixName: '',
  status: 0,
  dimensions: [],
  outputs: [{ key: 'default', label: bt('bpm.k0447') }],
  rows: [],
});

const addOutputCol = () => {
  const label = newOutputCol.label.trim();
  if (!label) {
    ElMessage.warning(bt('bpm.k1211'));
    return;
  }
  if (editorForm.outputs.some((o) => o.label === label)) {
    ElMessage.warning(bt('bpm.k0526'));
    return;
  }
  // 英文 Key 由系统生成，运维只需填写中文名称
  let key = deriveCodeFromName(label, 'col_');
  while (editorForm.outputs.some((o) => o.key === key)) {
    key = generateCode('col');
  }
  editorForm.outputs.push({ key, label });
  editorForm.rows.forEach((r) => {
    if (!r.outputs[key]) r.outputs[key] = [];
  });
  newOutputCol.label = '';
};

const removeOutputCol = (idx: number) => {
  const removed = editorForm.outputs.splice(idx, 1)[0];
  if (removed) {
    editorForm.rows.forEach((r) => delete r.outputs[removed.key]);
  }
};

const moveRow = (idx: number, delta: number) => {
  const target = idx + delta;
  if (target < 0 || target >= editorForm.rows.length) return;
  const rows = editorForm.rows;
  [rows[idx], rows[target]] = [rows[target], rows[idx]];
  rows.forEach((r, i) => {
    r.priority = (i + 1) * 10;
  });
};

const loadBaseOptions = async () => {
  const [users, depts, roles] = await Promise.all([
    userOptions.value.length ? Promise.resolve(userOptions.value) : getSimpleUserList().catch(() => []),
    deptOptions.value.length ? Promise.resolve(deptOptions.value) : getSimpleDeptList().catch(() => []),
    roleOptions.value.length ? Promise.resolve(roleOptions.value) : getSimpleRoleList().catch(() => []),
  ]);
  userOptions.value = users || [];
  deptOptions.value = depts || [];
  roleOptions.value = roles || [];
};

watch(
  () => [props.modelValue, props.matrixId, props.cloneId],
  async ([visible]) => {
    if (!visible) return;
    simResult.value = null;
    Object.keys(simVars).forEach((k) => delete simVars[k]);
    await loadBaseOptions();
    const loadId = props.matrixId || props.cloneId;
    if (loadId) {
      const detail: any = await defHttp.get({ url: `/bpm/matrix/get/${loadId}` });
      editorForm.id = props.matrixId ? detail.id : undefined;
      editorForm.matrixCode = props.matrixId ? detail.matrixCode : `${detail.matrixCode}_copy`;
      editorForm.matrixName = props.matrixId ? detail.matrixName : `${detail.matrixName} (副本)`;
      editorForm.status = detail.status ?? 0;
      editorForm.dimensions = detail.dimensions || [];
      editorForm.outputs = Array.isArray(detail.outputs) && detail.outputs.length
        ? detail.outputs
        : [{ key: 'default', label: bt('bpm.k0447') }];
      editorForm.rows = (detail.rows || []).map((r: any) => {
        const outMap: Record<string, string[]> = { ...(r.outputs || {}) };
        if ((!outMap.default || !outMap.default.length) && Array.isArray(r.actorIds) && r.actorIds.length) {
          outMap[editorForm.outputs[0].key] = [...r.actorIds];
        }
        editorForm.outputs.forEach((c) => {
          if (!outMap[c.key]) outMap[c.key] = [];
        });
        return {
          priority: r.priority ?? 10,
          conditions: { ...(r.conditions || {}) },
          actorIds: r.actorIds || [],
          outputs: outMap,
        };
      });
    } else {
      editorForm.id = undefined;
      editorForm.matrixCode = generateCode('matrix');
      editorForm.matrixName = '';
      editorForm.status = 0;
      editorForm.dimensions = props.formFields?.length ? [props.formFields[0].key] : ['startDeptId', 'amount'];
      editorForm.outputs = [
        { key: 'deptManager', label: bt('bpm.k1419') },
        { key: 'financeOwner', label: bt('bpm.k1312') },
      ];
      editorForm.rows = [{ priority: 10, conditions: {}, actorIds: [], outputs: { deptManager: [], financeOwner: [] } }];
    }
    simOutputKey.value = editorForm.outputs[0]?.key || '';
  },
  { immediate: true }
);

const addEditorRow = () => {
  const outputs: Record<string, string[]> = {};
  editorForm.outputs.forEach((c) => (outputs[c.key] = []));
  editorForm.rows.push({
    priority: (editorForm.rows.length + 1) * 10,
    conditions: {},
    actorIds: [],
    outputs,
  });
};

const duplicateRow = (idx: number) => {
  const cloned = JSON.parse(JSON.stringify(editorForm.rows[idx]));
  cloned.priority = (cloned.priority || 10) + 5;
  editorForm.rows.splice(idx + 1, 0, cloned);
};

const saveEditor = async () => {
  if (!editorForm.matrixCode || !editorForm.matrixName) {
    ElMessage.warning(bt('bpm.k1210'));
    return;
  }
  saving.value = true;
  try {
    const firstKey = editorForm.outputs[0]?.key;
    const rows = editorForm.rows.map((r) => ({
      priority: r.priority,
      conditions: r.conditions,
      outputs: r.outputs,
      actorIds: firstKey ? (r.outputs[firstKey] || []) : [],
    }));
    await defHttp.post({
      url: '/bpm/matrix/save',
      data: {
        id: editorForm.id,
        matrixCode: editorForm.matrixCode,
        matrixName: editorForm.matrixName,
        status: editorForm.status,
        dimensions: editorForm.dimensions,
        outputs: editorForm.outputs,
        rows,
      },
    });
    ElMessage.success(bt('bpm.k0474'));
    emit('saved', editorForm.matrixCode);
    emit('update:modelValue', false);
  } finally {
    saving.value = false;
  }
};

const runSimulate = async () => {
  simulating.value = true;
  try {
    simResult.value = await defHttp.post({
      url: '/bpm/matrix/simulate',
      data: {
        matrixCode: editorForm.matrixCode,
        targetOutputKey: simOutputKey.value,
        variables: { ...simVars },
      },
    });
  } finally {
    simulating.value = false;
  }
};

onMounted(loadBaseOptions);
</script>
