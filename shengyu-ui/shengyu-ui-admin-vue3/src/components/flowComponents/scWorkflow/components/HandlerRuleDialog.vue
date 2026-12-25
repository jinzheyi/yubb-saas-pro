<template>
  <el-dialog
    :model-value="modelValue"
    :fullscreen="isFullscreen"
    width="940px"
    top="4vh"
    append-to-body
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-semibold text-slate-800">{{ $t('bpm.k0245') }}</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>
    <div class="space-y-4">
      <!-- 运维快速配置向导 -->
      <div class="flex items-center justify-between rounded-lg border border-indigo-100 bg-indigo-50/60 px-3.5 py-2 text-[12px] text-indigo-900">
        <div class="flex items-center gap-2">
          <span class="rounded bg-indigo-600 px-1.5 py-0.5 text-[10px] font-semibold text-white">{{ $t('bpm.k1423') }}</span>
          <span>
            <b>{{ $t('bpm.k0035') }}</b>{{ $t('bpm.k1474') }} <b>{{ $t('bpm.k0039') }}</b>{{ $t('bpm.k1472') }} <b>{{ $t('bpm.k0040') }}</b>{{ $t('bpm.k1473') }} <b>{{ $t('bpm.k0042') }}</b>{{ $t('bpm.k1463') }}
          </span>
        </div>
      </div>

      <!-- ① 触发条件（多情况分流） -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5">
        <div class="mb-2.5 flex items-center justify-between">
          <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
            <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">1</span>
            <span>{{ $t('bpm.k1153') }}</span>
            <FieldHelpTip :content="$t('bpm.k0320')" />
          </div>
          <el-radio-group v-model="condEnabled" size="small">
            <el-radio-button :value="false">{{ $t('bpm.k0768') }}</el-radio-button>
            <el-radio-button :value="true">{{ $t('bpm.k0679') }}</el-radio-button>
          </el-radio-group>
        </div>

        <div v-if="condEnabled" class="space-y-2 rounded bg-white p-2.5 border border-slate-100">
          <ConditionBuilder
            v-model="draft.conditions"
            mode="flat"
            :form-structure="formStructure"
            :logic="draft.conditionLogic"
            :options-provider="getFieldValueOptions"
            @update:logic="(v) => (draft.conditionLogic = v)"
          />
        </div>
      </div>

      <!-- ② 动作类型与核心配置 -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">2</span>
          <span>{{ $t('bpm.k0248') }}</span>
          <FieldHelpTip :content="$t('bpm.k0117')" />
        </div>

        <el-form label-width="110px" size="small">
          <el-form-item :label="$t('bpm.k0246')">
            <el-input v-model="draft.label" :placeholder="$t('bpm.k0317')" />
          </el-form-item>

          <el-form-item :label="$t('bpm.k0247')" required>
            <el-select v-model="draft.actionCode" filterable :placeholder="$t('bpm.k1260')" style="width: 100%" @change="handleActionChange">
              <el-option-group v-for="grp in groupedActionOptions" :key="grp.label" :label="grp.label">
                <el-option v-for="act in grp.options" :key="act.actionCode" :label="act.actionName" :value="act.actionCode">
                  <div class="flex items-center justify-between gap-4">
                    <div class="flex items-center gap-1.5">
                      <span>{{ act.actionName }}</span>
                      <span class="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-[10px] text-slate-500">{{ act.actionCode }}</span>
                    </div>
                    <span class="text-xs text-slate-400 truncate max-w-[340px]">{{ act.description || act.sourceLocation }}</span>
                  </div>
                </el-option>
              </el-option-group>
            </el-select>
          </el-form-item>

          <!-- 动作来源与参数说明卡片 -->
          <div v-if="selectedActionMeta" class="mb-3 ml-[110px] rounded-md border border-slate-200 bg-white px-3 py-2 text-[12px] space-y-1.5">
            <div class="flex flex-wrap items-center justify-between gap-2">
              <div class="flex items-center gap-2 text-slate-700">
                <el-tag size="small" :type="selectedActionMeta.category === 'builtin' ? 'success' : selectedActionMeta.category === 'backend_action' ? 'primary' : 'warning'" effect="light">
                  {{ selectedActionMeta.sourceType || (selectedActionMeta.category === 'builtin' ? $t('bpm.actionBuiltin') : $t('bpm.actionExternal')) }}
                </el-tag>
                <span class="font-medium">{{ selectedActionMeta.sourceLocation || selectedActionMeta.description }}</span>
                <span class="font-mono text-[11px] text-slate-400">code: {{ selectedActionMeta.actionCode }}</span>
              </div>
              <el-button
                v-if="selectedActionMeta.inputParams?.length"
                type="primary"
                link
                size="small"
                @click="applyRecommendedInputs(true)"
              >
                {{ $t('bpm.k0049') }}
              </el-button>
            </div>
            <div v-if="selectedActionMeta.description" class="text-slate-500">{{ selectedActionMeta.description }}</div>
            <div v-if="selectedActionMeta.inputParams?.length || selectedActionMeta.outputParams?.length" class="flex flex-wrap gap-x-4 gap-y-1 pt-0.5 text-[11px]">
              <div v-if="selectedActionMeta.inputParams?.length" class="text-slate-600">
                <span class="font-medium text-slate-700">{{ $t('bpm.k1448') }}</span>
                <span v-for="(p, idx) in selectedActionMeta.inputParams" :key="p.key">
                  <code class="rounded bg-slate-100 px-1 text-indigo-700">{{ p.key }}</code>({{ p.label }})<span v-if="idx < selectedActionMeta.inputParams.length - 1">、</span>
                </span>
              </div>
              <div v-if="selectedActionMeta.outputParams?.length" class="text-slate-600">
                <span class="font-medium text-slate-700">{{ $t('bpm.k1356') }}</span>
                <span v-for="(p, idx) in selectedActionMeta.outputParams" :key="p.key">
                  <code class="rounded bg-slate-100 px-1 text-emerald-700">{{ p.key }}</code>({{ p.label }})<span v-if="idx < selectedActionMeta.outputParams.length - 1">、</span>
                </span>
              </div>
            </div>
          </div>

          <!-- 免代码：表单字段赋值 -->
          <template v-if="draft.actionCode === 'set_field'">
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k1313') }}</span>
                  <FieldHelpTip :content="$t('bpm.k0490')" />
                </span>
              </template>
              <div class="w-full space-y-2 rounded bg-white p-2.5 border border-slate-100">
                <div v-for="(row, idx) in draft.fieldAssignments" :key="idx" class="flex items-center gap-2">
                  <FlowFieldSelect
                    v-model="row.targetField"
                    :form-structure="formStructure"
                    :include-system-vars="false"
                    :placeholder="$t('bpm.k0984')"
                    size="small"
                    style="width: 200px"
                  />
                  <span class="text-slate-400">=</span>
                  <el-select v-model="row.sourceType" size="small" style="width: 110px" @change="row.sourceValue = ''">
                    <el-option :label="$t('bpm.k0365')" value="fixed" />
                    <el-option :label="$t('bpm.k1126')" value="formField" />
                    <el-option :label="$t('bpm.k1040')" value="systemVar" />
                  </el-select>
                  <FlowFieldSelect
                    v-if="row.sourceType === 'formField'"
                    v-model="row.sourceValue"
                    :form-structure="formStructure"
                    :placeholder="$t('bpm.k1392')"
                    size="small"
                    class="flex-1"
                  />
                  <el-select v-else-if="row.sourceType === 'systemVar'" v-model="row.sourceValue" :placeholder="$t('bpm.k1394')" size="small" class="flex-1">
                    <el-option :label="$t('bpm.k0588')" value="now" />
                    <el-option :label="$t('bpm.k0586')" value="today" />
                    <el-option :label="$t('bpm.k0890')" value="instanceId" />
                    <el-option :label="$t('bpm.k0272')" value="startUserId" />
                    <el-option :label="$t('bpm.k0275')" value="startUserName">{{ $t('bpm.k0276') }}</el-option>
                    <el-option :label="$t('bpm.k0578')" value="operatorId" />
                    <el-option :label="$t('bpm.k0580')" value="operatorName" />
                    <el-option :label="$t('bpm.k0600')" value="nodeName" />
                    <el-option :label="$t('bpm.k0469')" value="actionType" />
                  </el-select>
                  <el-input v-else v-model="row.sourceValue" :placeholder="$t('bpm.k1341')" size="small" class="flex-1" />
                  <el-button link type="danger" size="small" :icon="Delete" @click="draft.fieldAssignments.splice(idx, 1)" />
                </div>
                <el-button link type="primary" size="small" :icon="Plus" @click="addFieldAssignment">{{ $t('bpm.k0941') }}</el-button>
              </div>
            </el-form-item>
          </template>

          <!-- 免代码：规则校验拦截 -->
          <template v-else-if="draft.actionCode === 'validate_rule'">
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k1415') }}</span>
                  <FieldHelpTip :content="$t('bpm.k0309')" />
                </span>
              </template>
              <div class="w-full space-y-2 rounded bg-white p-2.5 border border-slate-100">
                <div class="flex items-center gap-2 text-[12px] text-slate-600">
                  <span>{{ $t('bpm.k0856') }}</span>
                  <el-radio-group v-model="draft.validateLogic" size="small">
                    <el-radio value="AND">{{ $t('bpm.k0615') }}</el-radio>
                    <el-radio value="OR">{{ $t('bpm.k0947') }}</el-radio>
                  </el-radio-group>
                </div>
                <div v-for="(r, idx) in draft.validateRules" :key="idx" class="flex items-center gap-2">
                  <FlowFieldSelect
                    v-model="r.field"
                    :form-structure="formStructure"
                    :placeholder="$t('bpm.k1386')"
                    size="small"
                    style="width: 200px"
                  />
                  <el-select v-model="r.op" size="small" style="width: 115px">
                    <el-option v-for="op in OP_OPTIONS" :key="op.value" :label="op.label" :value="op.value" />
                  </el-select>
                  <template v-if="r.op !== 'empty' && r.op !== 'not_empty'">
                    <el-select v-model="r.valueType" size="small" style="width: 92px" @change="r.value = ''">
                      <el-option :label="$t('bpm.k0365')" value="fixed" />
                      <el-option :label="$t('bpm.k1126')" value="field" />
                    </el-select>
                    <FlowFieldSelect
                      v-if="r.valueType === 'field'"
                      v-model="r.value"
                      :form-structure="formStructure"
                      :placeholder="$t('bpm.k1383')"
                      size="small"
                      class="flex-1"
                    />
                    <el-input
                      v-else
                      v-model="r.value"
                      :placeholder="$t('bpm.k0814')"
                      size="small"
                      class="flex-1"
                    />
                  </template>
                  <span v-else class="flex-1 text-[12px] text-slate-400">{{ $t('bpm.k0770') }}</span>
                  <el-button link type="danger" size="small" :icon="Delete" @click="draft.validateRules.splice(idx, 1)" />
                </div>
                <el-button link type="primary" size="small" :icon="Plus" @click="addValidateRule">{{ $t('bpm.k0937') }}</el-button>
              </div>
            </el-form-item>
            <el-form-item :label="$t('bpm.k0668')" required>
              <el-input v-model="draft.errorMessage" :placeholder="$t('bpm.k0415')" />
            </el-form-item>
          </template>

          <!-- 数据源 -->
          <el-form-item v-else-if="draft.actionCode === 'datasource'" :label="$t('bpm.k1388')" required>
            <el-select v-model="draft.dsCode" filterable :placeholder="$t('bpm.k1384')" style="width: 100%">
              <el-option v-for="ds in dataSourceOptions" :key="ds.dsCode" :label="`${ds.dsName} (${ds.dsCode})`" :value="ds.dsCode" />
            </el-select>
          </el-form-item>

          <!-- Spring Bean -->
          <template v-else-if="draft.actionCode === 'spring_bean'">
            <el-form-item required>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  <span>{{ $t('bpm.k0527') }}</span>
                  <FieldHelpTip :content="CODE_FIELD_HELP.beanName" />
                </span>
              </template>
              <BeanMethodSelect
                :bean-name="draft.beanName"
                :method-name="draft.methodName"
                :beans="beanOptions"
                size="small"
                @update:bean-name="(v) => (draft.beanName = v)"
                @update:method-name="(v) => (draft.methodName = v)"
              />
            </el-form-item>
          </template>
          <!-- HTTP Webhook -->
          <el-form-item v-else-if="draft.actionCode === 'http_webhook'" :label="$t('bpm.k0360')" required>
            <div class="flex w-full gap-2">
              <el-select v-model="draft.method" style="width: 100px">
                <el-option label="POST" value="POST" />
                <el-option label="GET" value="GET" />
              </el-select>
              <el-input v-model="draft.url" placeholder="https://..." class="flex-1" />
            </div>
          </el-form-item>
        </el-form>
      </div>

      <!-- ③ 参数映射与出参回写（外部/数据源/Bean动作显示） -->
      <div v-if="needsParamMapping" class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">3</span>
          <span>{{ $t('bpm.k0267') }}</span>
          <FieldHelpTip :content="$t('bpm.k0177')" />
        </div>

        <div class="space-y-2">
          <div class="text-[12px] font-medium text-slate-600">{{ $t('bpm.k0175') }}</div>
          <ParamMappingEditor
            v-model="draft.paramMappings"
            :form-structure="formStructure"
            :param-options="draft.actionCode === 'datasource' ? dsParamOptions : null"
            :param-help="CODE_FIELD_HELP.paramKey"
            size="small"
            add-text="添加入参映射"
          />
        </div>

        <div class="space-y-2 border-t border-slate-200 pt-2.5">
          <div class="text-[12px] font-medium text-slate-600">{{ $t('bpm.k0205') }}</div>
          <OutputMappingEditor
            v-model="draft.outputMapping"
            :form-structure="formStructure"
            :return-help="CODE_FIELD_HELP.returnKey"
            size="small"
            add-text="添加出参回写"
          />
        </div>
      </div>

      <!-- ④ 执行策略与在线试算 -->
      <div class="rounded-lg border border-slate-200 bg-slate-50/50 p-3.5 space-y-3">
        <div class="flex items-center gap-1.5 text-[13px] font-semibold text-slate-800">
          <span class="inline-flex h-5 w-5 items-center justify-center rounded-full bg-indigo-100 text-[11px] text-indigo-700">4</span>
          <span>{{ $t('bpm.k0650') }}</span>
        </div>

        <div class="flex flex-wrap items-center gap-4 text-[12px]">
          <div v-if="showOnAction" class="flex items-center gap-1.5">
            <span class="text-slate-600">{{ $t('bpm.k1150') }}</span>
            <el-select v-model="draft.onAction" size="small" style="width: 120px">
              <el-option :label="$t('bpm.k0098')" value="approve" />
              <el-option :label="$t('bpm.k0106')" value="reject" />
              <el-option :label="$t('bpm.k0182')" value="all" />
            </el-select>
          </div>
          <div v-if="showSyncMode" class="flex items-center gap-1.5">
            <span class="text-slate-600">{{ $t('bpm.k0092') }}</span>
            <el-select v-model="draft.syncMode" size="small" style="width: 120px">
              <el-option :label="$t('bpm.k0328')" value="sync" />
              <el-option :label="$t('bpm.k0563')" value="async" />
            </el-select>
          </div>
          <div v-if="showOnError" class="flex items-center gap-1.5">
            <span class="text-slate-600">{{ $t('bpm.k0561') }}</span>
            <el-select v-model="draft.onError" size="small" style="width: 120px">
              <el-option :label="$t('bpm.k0406')" value="block" />
              <el-option :label="$t('bpm.k0405')" value="ignore" />
            </el-select>
          </div>
        </div>

        <!-- 沙箱试算 -->
        <div class="rounded border border-indigo-100 bg-indigo-50/40 p-2.5 space-y-2">
          <div class="flex items-center justify-between">
            <span class="text-[12px] font-medium text-indigo-900">{{ $t('bpm.k0862') }}</span>
            <div class="flex items-center gap-3">
              <el-checkbox v-if="needsParamMapping" v-model="realExecute" size="small">{{ $t('bpm.k0990') }}</el-checkbox>
              <el-button type="primary" plain size="small" :loading="testing" @click="runSandboxTest">{{ $t('bpm.k1170') }}</el-button>
            </div>
          </div>
          <div class="space-y-2">
            <div class="text-[12px] text-slate-500">
              {{ $t('bpm.k0673') }}
            </div>
            <div v-for="(r, idx) in simRows" :key="idx" class="flex items-center gap-2">
              <el-input v-model="r.key" size="small" class="font-mono" style="width: 220px" :placeholder="$t('bpm.k0305')">
                <template #prepend>{{ r.label || $t('bpm.k0303') }}</template>
              </el-input>
              <span class="text-slate-400">=</span>
              <el-input v-model="r.value" size="small" :placeholder="$t('bpm.k0860')" class="flex-1" />
              <el-button link type="danger" size="small" :icon="Delete" @click="simRows.splice(idx, 1)" />
            </div>
            <div class="flex items-center gap-2">
              <el-input v-model="newSimKey" size="small" style="width: 220px" :placeholder="$t('bpm.k0195')" />
              <el-button size="small" :icon="Plus" @click="addSimRow">{{ $t('bpm.k0930') }}</el-button>
            </div>
          </div>
          <div v-if="testResult" class="rounded bg-white p-2 text-[12px] border border-indigo-100 space-y-1">
            <div>
              {{ $t('bpm.k0840') }}
              <el-tag :type="testResult.conditionMatched ? 'success' : 'info'" size="small">
                {{ testResult.conditionMatched ? $t('bpm.k0352') : $t('bpm.k0821') }}
              </el-tag>
            </div>
            <div v-if="testResult.resolvedParams" class="text-slate-600">
              {{ $t('bpm.k1142') }}<code>{{ JSON.stringify(testResult.resolvedParams) }}</code>
            </div>
            <div v-if="testResult.result" class="text-slate-700">
              {{ $t('bpm.k0651') }}<code>{{ JSON.stringify(testResult.result) }}</code>
            </div>
            <div v-if="testResult.error" class="text-red-600">错误：{{ testResult.error }}</div>
            <div v-if="testResult.message && !testResult.result" class="text-slate-500">{{ testResult.message }}</div>
          </div>
        </div>
      </div>
    </div>

    <template #footer>
      <el-button @click="$emit('update:modelValue', false)">{{ $t('bpm.k0293') }}</el-button>
      <el-button type="primary" @click="confirmSave">{{ $t('bpm.k1011') }}</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue';
import { Delete, Plus } from '@element-plus/icons-vue';
import { ElMessage } from 'element-plus';
import { defHttp } from '@/config/axios/defHttpCompat';
import { resolveFieldValueOptions } from '../utils/fieldValueOptions';
import FieldHelpTip from './FieldHelpTip.vue';
import FlowFieldSelect from './FlowFieldSelect.vue';
import ConditionBuilder from './ConditionBuilder.vue';
import BeanMethodSelect from './BeanMethodSelect.vue';
import ParamMappingEditor from './ParamMappingEditor.vue';
import OutputMappingEditor from './OutputMappingEditor.vue';
import { CODE_FIELD_HELP, extractDataSourceParams } from '../utils/codeField.js';
import WindowZoomToggle from './WindowZoomToggle.vue';
import { bt } from '@/utils/bpmI18n'
import { localizeBpmAction } from '@/utils/bpmActionI18n'

const props = defineProps<{
  modelValue: boolean;
  ruleData?: Record<string, any> | null;
  formStructure?: Record<string, any>;
  actionOptions: any[];
  dataSourceOptions: any[];
  beanOptions: any[];
  showSyncMode?: boolean;
  showOnAction?: boolean;
  showOnError?: boolean;
}>();

const emit = defineEmits(['update:modelValue', 'confirm']);

const OP_OPTIONS = [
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

/** 数据源动作：参数名从所选数据源配置中自动识别 */
const dsParamOptions = computed(() =>
  extractDataSourceParams((props.dataSourceOptions || []).find((d: any) => d && d.dsCode === draft.dsCode))
);

const isFullscreen = ref(false);
const condEnabled = ref(false);
const realExecute = ref(false);
const testing = ref(false);
const testResult = ref<any>(null);
/** 试算变量：以「变量名 = 值」行的方式编辑，底层仍以 JSON 保存 */
const simRows = ref<Array<{ key: string; value: string; label?: string }>>([]);
const newSimKey = ref('');

const syncSimRowsFromJson = () => {
  try {
    const obj = JSON.parse(simVarsJson.value || '{}');
    const labelMap: Record<string, string> = {};
    (props.formStructure?.fields || []).forEach((f: any) => {
      if (f?.key) labelMap[f.key] = f.label || f.key;
    });
    simRows.value = Object.entries(obj || {}).map(([key, value]) => ({
      key,
      value: value === null || value === undefined ? '' : String(value),
      label: labelMap[key],
    }));
  } catch {
    simRows.value = [];
  }
};
const buildSimVars = () => {
  const vars: Record<string, any> = {};
  simRows.value.forEach((r) => {
    if (r.key) vars[r.key] = r.value;
  });
  return vars;
};
const addSimRow = () => {
  const key = newSimKey.value.trim();
  if (!key) {
    ElMessage.warning(bt('bpm.k1232'));
    return;
  }
  if (simRows.value.some((r) => r.key === key)) {
    ElMessage.warning(bt('bpm.k1177'));
    return;
  }
  simRows.value.push({ key, value: '' });
  newSimKey.value = '';
};
const simVarsJson = ref('{}');

const draft = reactive<any>({
  order: 1,
  label: '',
  actionCode: 'set_field',
  conditionLogic: 'AND',
  conditions: [],
  fieldAssignments: [],
  validateLogic: 'AND',
  validateRules: [],
  errorMessage: '',
  dsCode: '',
  beanName: '',
  methodName: '',
  method: 'POST',
  url: '',
  syncMode: 'sync',
  onAction: 'approve',
  onError: 'block',
  paramMappings: [],
  outputMapping: [],
});

// 选项解析统一走 fieldValueOptions（静态/字典/数据源三合一，条件分支与触发器共用）
const getFieldValueOptions = (fieldKey: string): Array<{ label: string; value: string }> => {
  return resolveFieldValueOptions(props.formStructure, fieldKey) as Array<{ label: string; value: string }>;
};

const needsParamMapping = computed(() => !['set_field', 'validate_rule', 'system_log'].includes(draft.actionCode));

const selectedActionMeta = computed(() => {
  const found = (props.actionOptions || []).find((a: any) => a.actionCode === draft.actionCode);
  return found ? localizeBpmAction(found) : null;
});

const groupedActionOptions = computed(() => {
  const list = (props.actionOptions || []).map((a: any) => localizeBpmAction(a));
  const builtin: any[] = [];
  const backend: any[] = [];
  const integration: any[] = [];
  for (const act of list) {
    if (act.category === 'builtin' || ['set_field', 'validate_rule'].includes(act.actionCode)) {
      builtin.push(act);
    } else if (act.category === 'backend_action' || act.sourceType === '@BpmAction' || (act.inputParams && act.inputParams.length)) {
      backend.push(act);
    } else {
      integration.push(act);
    }
  }
  const groups: Array<{ label: string; options: any[] }> = [];
  if (builtin.length) groups.push({ label: bt('bpm.k0168'), options: builtin });
  if (backend.length) groups.push({ label: bt('bpm.k0338'), options: backend });
  if (integration.length) groups.push({ label: bt('bpm.k1412'), options: integration });
  return groups;
});

const applyRecommendedInputs = (overwrite = false) => {
  const meta = selectedActionMeta.value;
  if (!meta || !Array.isArray(meta.inputParams) || !meta.inputParams.length) return;
  if (!overwrite && draft.paramMappings.length > 0) return;
  draft.paramMappings = meta.inputParams.map((p: any) => ({
    targetKey: p.key,
    sourceType: p.defaultSourceType || 'formField',
    sourceValue: p.defaultSourceValue || p.key,
  }));
  // 同步更新模拟试算变量 JSON
  try {
    const sample = JSON.parse(simVarsJson.value || '{}');
    draft.paramMappings.forEach((p: any) => {
      if (p.sourceType === 'formField' && p.sourceValue && !(p.sourceValue in sample)) {
        sample[p.sourceValue] = '';
      }
    });
    simVarsJson.value = JSON.stringify(sample, null, 2);
    syncSimRowsFromJson();
  } catch {
    // ignore
  }
};

const handleActionChange = () => {
  if (draft.paramMappings.length === 0) {
    applyRecommendedInputs(false);
  }
};

const normalizeOutputMapping = (raw: any) => {
  if (Array.isArray(raw)) return JSON.parse(JSON.stringify(raw));
  if (raw && typeof raw === 'object') {
    return Object.entries(raw).map(([sourceKey, targetField]) => ({ sourceKey, targetField }));
  }
  return [];
};

watch(
  () => [props.modelValue, props.ruleData],
  ([visible]) => {
    if (!visible) return;
    testResult.value = null;
    const src = props.ruleData ? JSON.parse(JSON.stringify(props.ruleData)) : {};
    draft.order = src.order ?? 1;
    draft.label = src.label || '';
    draft.actionCode = src.actionCode || 'set_field';
    draft.conditionLogic = src.conditionLogic || 'AND';
    draft.conditions = Array.isArray(src.conditions)
      ? src.conditions.map((c: any) => ({ ...c, valueType: c.valueType || 'fixed' }))
      : [];
    condEnabled.value = draft.conditions.length > 0;
    draft.fieldAssignments = Array.isArray(src.fieldAssignments) && src.fieldAssignments.length
      ? src.fieldAssignments
      : [{ targetField: '', sourceType: 'fixed', sourceValue: '' }];
    draft.validateLogic = src.validateLogic || 'AND';
    draft.validateRules = Array.isArray(src.validateRules) && src.validateRules.length
      ? src.validateRules.map((r: any) => ({ ...r, valueType: r.valueType || 'fixed' }))
      : [{ field: '', op: 'not_empty', value: '' }];
    draft.errorMessage = src.errorMessage || '';
    draft.dsCode = src.dsCode || '';
    draft.beanName = src.beanName || '';
    draft.methodName = src.methodName || '';
    draft.method = src.method || 'POST';
    draft.url = src.url || '';
    draft.syncMode = src.syncMode || 'sync';
    draft.onAction = src.onAction || 'approve';
    draft.onError = src.onError || 'block';
    draft.paramMappings = Array.isArray(src.paramMappings) ? src.paramMappings : [];
    draft.outputMapping = normalizeOutputMapping(src.outputMapping);

    // 自动预填充模拟 JSON 的字段名，方便运维直接填值试算
    const sample: Record<string, any> = {};
    draft.conditions.forEach((c: any) => {
      if (c.field) sample[c.field] = c.valueType === 'field' ? '' : (c.value || '');
      if (c.valueType === 'field' && c.value && !(c.value in sample)) sample[c.value] = '';
    });
    draft.validateRules.forEach((r: any) => {
      if (r.field && !(r.field in sample)) sample[r.field] = '';
      if (r.valueType === 'field' && r.value && !(r.value in sample)) sample[r.value] = '';
    });
    draft.paramMappings.forEach((p: any) => {
      if (p.sourceType === 'formField' && p.sourceValue && !(p.sourceValue in sample)) {
        sample[p.sourceValue] = '';
      }
    });
    simVarsJson.value = JSON.stringify(sample, null, 2);
    syncSimRowsFromJson();
  },
  { immediate: true }
);

const addFieldAssignment = () => draft.fieldAssignments.push({ targetField: '', sourceType: 'fixed', sourceValue: '' });
const addValidateRule = () => draft.validateRules.push({ field: '', op: 'not_empty', valueType: 'fixed', value: '' });

const buildPayload = () => {
  const payload: Record<string, any> = {
    order: draft.order,
    label: draft.label,
    actionCode: draft.actionCode,
    conditionLogic: draft.conditionLogic,
    conditions: condEnabled.value ? draft.conditions.filter((c: any) => c.field) : [],
    syncMode: draft.syncMode,
    onAction: draft.onAction,
    onError: draft.onError,
  };
  if (draft.actionCode === 'set_field') {
    payload.fieldAssignments = draft.fieldAssignments.filter((r: any) => r.targetField);
  } else if (draft.actionCode === 'validate_rule') {
    payload.validateLogic = draft.validateLogic;
    payload.validateRules = draft.validateRules.filter((r: any) => r.field);
    payload.errorMessage = draft.errorMessage;
  } else {
    payload.dsCode = draft.dsCode;
    payload.beanName = draft.beanName;
    payload.methodName = draft.methodName;
    payload.method = draft.method;
    payload.url = draft.url;
    payload.paramMappings = draft.paramMappings.filter((p: any) => p.targetKey);
    payload.outputMapping = draft.outputMapping.filter((o: any) => o.sourceKey && o.targetField);
  }
  return payload;
};

const runSandboxTest = async () => {
  const vars = buildSimVars();
  testing.value = true;
  try {
    testResult.value = await defHttp.post({
      url: '/bpm/trigger/test-hook',
      data: {
        hookConfig: buildPayload(),
        variables: vars,
        realExecute: realExecute.value,
      },
    });
  } finally {
    testing.value = false;
  }
};

const confirmSave = () => {
  if (draft.actionCode === 'validate_rule' && !draft.errorMessage) {
    ElMessage.warning(bt('bpm.k1213'));
    return;
  }
  if (draft.actionCode === 'datasource' && !draft.dsCode) {
    ElMessage.warning(bt('bpm.k1261'));
    return;
  }
  emit('confirm', buildPayload());
  emit('update:modelValue', false);
};
</script>
