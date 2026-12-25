<template>
  <el-dialog
    :model-value="modelValue"
    :fullscreen="fullscreen"
    width="720px"
    top="5vh"
    append-to-body
    destroy-on-close
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-semibold text-slate-800">{{ form.id ? $t('bpm.k1073') : $t('bpm.k0761') }}</span>
        <WindowZoomToggle v-model="fullscreen" />
      </div>
    </template>

    <div class="mb-3 rounded-lg border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-xs leading-5 text-slate-600">
      <b>{{ $t('bpm.k0745') }}</b>{{ $t('bpm.k0048') }}
    </div>

    <el-form :model="form" label-width="110px">
      <el-form-item :label="$t('bpm.k0743')" required>
        <el-input v-model="form.dsName" :placeholder="$t('bpm.k0413')" maxlength="60" @blur="onNameBlur" />
      </el-form-item>
      <el-form-item required>
        <template #label><span>{{ $t('bpm.k0750') }}</span></template>
        <CodeField
          v-model="form.dsCode"
          :allow-custom="!form.id"
          :readonly="!!form.id"
          :disabled="!!form.id"
          auto-prefix="ds"
          :help="CODE_FIELD_HELP.dsCode"
          :check-unique="checkDsCodeUnique"
          @change="onCodeChange"
        />
      </el-form-item>
      <el-form-item :label="$t('bpm.k0749')" required>
        <el-select v-model="form.dsType" style="width: 100%" :disabled="!!form.id" @change="onTypeChange">
          <el-option v-for="t in DS_TYPES" :key="t.value" :label="t.label" :value="t.value">
            <div class="flex items-center justify-between gap-4">
              <span>{{ t.label }}</span>
              <span class="text-xs text-slate-400">{{ t.desc }}</span>
            </div>
          </el-option>
        </el-select>
      </el-form-item>

      <!-- 字典 -->
      <template v-if="form.dsType === 'DICT'">
        <el-form-item :label="$t('bpm.k0739')" required>
          <el-select v-model="form.dictType" filterable :placeholder="$t('bpm.k1395')" style="width: 100%">
            <el-option v-for="d in dictTypes" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
      </template>

      <!-- SQL -->
      <template v-else-if="form.dsType === 'SQL_QUERY'">
        <el-form-item required>
          <template #label><span>{{ $t('bpm.k0852') }}</span></template>
          <div class="w-full">
            <el-input
              v-model="form.sql"
              type="textarea"
              :rows="6"
              class="font-mono"
              placeholder="SELECT id, name, balance FROM hr_leave_balance WHERE user_id = :userId"
            />
            <div class="mt-1 text-xs leading-5 text-slate-400">
              {{ $t('bpm.k0310') }} <code>{{ $t('bpm.k0013') }}</code> {{ $t('bpm.k0687') }} <code>:userId</code>{{ $t('bpm.k1477') }}
              <el-tag v-for="p in sqlParams" :key="p" size="small" class="ml-1">{{ p }}</el-tag>
              <span v-if="!sqlParams.length">{{ $t('bpm.k0766') }}</span>
              <div class="mt-0.5">{{ $t('bpm.k0291') }}<code>userId</code> / <code>tenantId</code> {{ $t('bpm.k0815') }}</div>
            </div>
          </div>
        </el-form-item>
        <el-form-item>
          <el-checkbox v-model="form.singleRow">{{ $t('bpm.k0312') }}</el-checkbox>
          <span class="ml-2 text-xs text-slate-400">{{ $t('bpm.k0061') }}</span>
        </el-form-item>
      </template>

      <!-- HTTP -->
      <template v-else-if="form.dsType === 'HTTP_API'">
        <el-form-item :label="$t('bpm.k1218')" required>
          <el-radio-group v-model="form.method">
            <el-radio-button value="GET">GET</el-radio-button>
            <el-radio-button value="POST">POST</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-form-item :label="$t('bpm.k0684')" required>
          <el-input v-model="form.url" placeholder="https://api.example.com/leave/balance" />
          <div class="mt-1 w-full text-xs leading-5 text-slate-400">
            {{ $t('bpm.k0373') }}<code>${userId}</code> {{ $t('bpm.k0777') }}<code>${sys.userId}</code> {{ $t('bpm.k0988') }}
          </div>
        </el-form-item>
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              <span>{{ $t('bpm.k1215') }}</span>
              <FieldHelpTip :content="$t('bpm.k0439')" />
            </span>
          </template>
          <el-tabs v-model="httpTab" class="w-full">
            <el-tab-pane :label="$t('bpm.k0026')" name="query">
              <ParamRowsEditor
                v-model="form.queryParams"
                :insert-vars="insertVars"
                key-placeholder="参数名，如 userId"
                value-placeholder="值；点「变量」可插入系统变量或 ${入参名}"
                add-text="添加 Query 参数"
              />
            </el-tab-pane>
            <el-tab-pane v-if="form.method === 'POST'" :label="$t('bpm.k0018')" name="body">
              <el-radio-group v-model="form.bodyMode" size="small" class="mb-2">
                <el-radio-button value="kv">{{ $t('bpm.k1441') }}</el-radio-button>
                <el-radio-button value="raw">{{ $t('bpm.k0024') }}</el-radio-button>
              </el-radio-group>
              <ParamRowsEditor
                v-if="form.bodyMode === 'kv'"
                v-model="form.bodyParams"
                :insert-vars="insertVars"
                key-placeholder="字段名，如 leaveType"
                value-placeholder="值；点「变量」可插入系统变量或 ${入参名}"
                add-text="添加 Body 参数"
              />
              <div v-else>
                <el-input
                  ref="bodyTemplateRef"
                  v-model="form.bodyTemplate"
                  type="textarea"
                  :rows="5"
                  class="font-mono"
                  placeholder='{ "userId": "${userId}", "type": "annual" }'
                />
                <div class="mt-1 flex items-center gap-2">
                  <VarInsertDropdown :items="insertVars" @insert="(t) => insertIntoBodyTemplate(t)" />
                  <span class="text-xs text-slate-400">{{ $t('bpm.k0752') }}<code>${入参名}</code> {{ $t('bpm.k0120') }}</span>
                </div>
              </div>
            </el-tab-pane>
            <el-tab-pane :label="$t('bpm.k1216')" name="headers">
              <ParamRowsEditor
                v-model="form.headers"
                :insert-vars="insertVars"
                key-placeholder="名称，如 Authorization"
                value-placeholder="值，如 Bearer xxxx"
                add-text="添加请求头"
                allow-empty-key-tip="填写认证、Content-Type 等请求头"
              />
            </el-tab-pane>
          </el-tabs>
        </el-form-item>
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              <span>{{ $t('bpm.k1357') }}</span>
              <FieldHelpTip :content="$t('bpm.k0685')" />
            </span>
          </template>
          <el-input v-model="form.responsePath" :placeholder="$t('bpm.k0411')" class="font-mono" style="width: 320px" />
        </el-form-item>
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              <span>{{ $t('bpm.k0173') }}</span>
              <FieldHelpTip :content="$t('bpm.k0074')" />
            </span>
          </template>
          <div class="w-full space-y-2">
            <div v-for="(d, idx) in form.paramDefs" :key="idx" class="flex items-center gap-2">
              <el-input v-model="d.name" :placeholder="$t('bpm.k0266')" style="width: 180px" />
              <el-select v-model="d.source" style="width: 190px" @change="d.value = ''">
                <el-option :label="$t('bpm.k1308')" value="caller">
                  <span class="flex flex-col leading-4"><span>{{ $t('bpm.k1308') }}</span><span class="text-[11px] text-slate-400">{{ $t('bpm.k0976') }}</span></span>
                </el-option>
                <el-option :label="$t('bpm.k1041')" value="system">
                  <span class="flex flex-col leading-4"><span>{{ $t('bpm.k1040') }}</span><span class="text-[11px] text-slate-400">{{ $t('bpm.k1310') }}</span></span>
                </el-option>
                <el-option :label="$t('bpm.k0366')" value="fixed">
                  <span class="flex flex-col leading-4"><span>{{ $t('bpm.k0365') }}</span><span class="text-[11px] text-slate-400">{{ $t('bpm.k1309') }}</span></span>
                </el-option>
              </el-select>
              <el-select v-if="d.source === 'system'" v-model="d.value" :placeholder="$t('bpm.k1394')" class="flex-1">
                <el-option v-for="v in SYSTEM_VARS" :key="v.value" :label="v.label" :value="v.value">
                  <span class="flex flex-col leading-4"><span>{{ v.label }} <code class="font-mono text-xs text-slate-400">{{ v.value }}</code></span><span class="text-[11px] text-slate-400">{{ v.desc }}</span></span>
                </el-option>
              </el-select>
              <el-input v-else-if="d.source === 'fixed'" v-model="d.value" :placeholder="$t('bpm.k0365')" class="flex-1" />
              <span v-else class="flex-1 text-xs text-slate-400">{{ $t('bpm.k0975') }}</span>
              <el-button link type="danger" :icon="Delete" @click="form.paramDefs.splice(idx, 1)" />
            </div>
            <el-button link type="primary" :icon="Plus" @click="form.paramDefs.push({ name: '', source: 'caller', value: '' })">
              {{ $t('bpm.k0923') }}
            </el-button>
            <div class="text-xs leading-5 text-slate-400">
              {{ $t('bpm.k0047') }}
            </div>
          </div>
        </el-form-item>
      </template>

      <!-- Bean -->
      <template v-else-if="form.dsType === 'SPRING_BEAN'">
        <el-form-item required>
          <template #label>
            <span class="inline-flex items-center gap-1">
              <span>{{ $t('bpm.k0527') }}</span>
              <FieldHelpTip :content="CODE_FIELD_HELP.beanName" />
            </span>
          </template>
          <BeanMethodSelect
            :bean-name="form.beanName"
            :method-name="form.methodName"
            @update:bean-name="(v) => (form.beanName = v)"
            @update:method-name="(v) => (form.methodName = v)"
          />
        </el-form-item>
      </template>

      <el-form-item :label="$t('bpm.k1185')">
        <el-input v-model="form.remark" :placeholder="$t('bpm.k1061')" maxlength="200" />
      </el-form-item>
    </el-form>

    <div class="rounded-lg border border-indigo-100 bg-indigo-50/40 p-3">
      <div class="mb-2 flex items-center justify-between">
        <span class="text-[13px] font-medium text-indigo-900">{{ $t('bpm.k0371') }}</span>
        <el-button type="primary" plain size="small" :loading="testing" @click="runTest">{{ $t('bpm.k0559') }}</el-button>
      </div>
      <div v-if="paramKeys.length" class="mb-2 text-xs text-slate-600">
        {{ $t('bpm.k1172') }}
        <div class="mt-1 flex flex-wrap gap-2">
          <div v-for="k in paramKeys" :key="k" class="flex items-center gap-1">
            <span class="text-slate-500">{{ k }}</span>
            <el-input v-model="testParams[k]" size="small" style="width: 130px" :placeholder="$t('bpm.k0920')" />
          </div>
        </div>
      </div>
      <div v-if="defaultedParamKeys.length" class="mb-2 text-xs text-slate-500">
        {{ $t('bpm.k0115') }}
        <el-tag v-for="k in defaultedParamKeys" :key="k" size="small" type="success" class="ml-1">{{ k }}</el-tag>
        <div class="mt-1 leading-5">{{ $t('bpm.k1174') }}</div>
      </div>
      <div v-if="testOutput !== null" class="mt-2 max-h-48 overflow-auto rounded bg-slate-900 p-3 text-xs text-emerald-300">
        <pre class="m-0 whitespace-pre-wrap">{{ testOutput }}</pre>
      </div>
    </div>

    <template #footer>
      <el-button @click="$emit('update:modelValue', false)">{{ $t('bpm.k0293') }}</el-button>
      <el-button type="primary" :loading="saving" @click="submit">{{ $t('bpm.k0131') }}</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
  import { computed, reactive, ref, watch } from 'vue';
  import { Delete, Plus } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  import dictApi from '@/api/bpm/system/dict';
  import WindowZoomToggle from './WindowZoomToggle.vue';
  import FieldHelpTip from './FieldHelpTip.vue';
  import CodeField from './CodeField.vue';
  import BeanMethodSelect from './BeanMethodSelect.vue';
  import ParamRowsEditor from './ParamRowsEditor.vue';
  import VarInsertDropdown from './VarInsertDropdown.vue';
  import { CODE_FIELD_HELP, deriveCodeFromName, generateCode, insertAtCursor } from '../utils/codeField.js';
import { bt } from '@/utils/bpmI18n'

  const DS_TYPES = [
    { value: 'DICT', label: bt('bpm.k1042'), desc: bt('bpm.k1302') },
    { value: 'SQL_QUERY', label: bt('bpm.k0740'), desc: bt('bpm.k0645') },
    { value: 'HTTP_API', label: bt('bpm.k0392'), desc: bt('bpm.k1311') },
    { value: 'SPRING_BEAN', label: bt('bpm.k0340'), desc: bt('bpm.k1307') },
  ];

  /**
   * 数据源配置可用的系统变量（占位符均为 ${sys.变量名}，后端执行时替换为实际值；语义与 core 的 BpmSystemVars 保持一致）。
   * desc 会展示在「变量」下拉与入参定义的系统变量选择框里。
   */
  const SYSTEM_VARS = [
    { label: bt('bpm.k0594'), value: '${sys.userId}', desc: bt('bpm.k0604') },
    { label: bt('bpm.k0595'), value: '${sys.userNickname}', desc: bt('bpm.k0323') },
    { label: bt('bpm.k0597'), value: '${sys.tenantId}', desc: bt('bpm.k0596') },
    { label: bt('bpm.k0884'), value: '${sys.startUserId}', desc: bt('bpm.k0286') },
    { label: bt('bpm.k0885'), value: '${sys.startUserNickname}', desc: bt('bpm.k0324') },
    { label: bt('bpm.k0889'), value: '${sys.processInstanceId}', desc: bt('bpm.k0590') },
  ];

  const props = defineProps<{ modelValue: boolean; row?: any }>();
  const emit = defineEmits(['update:modelValue', 'saved']);

  const fullscreen = ref(false);
  const saving = ref(false);
  const testing = ref(false);
  const testOutput = ref<string | null>(null);
  const dictTypes = ref<any[]>([]);
  const testParams = reactive<Record<string, string>>({});

  const emptyForm = () => ({
    id: undefined,
    dsCode: '',
    dsName: '',
    dsType: 'DICT',
    remark: '',
    dictType: '',
    sql: '',
    singleRow: true,
    url: '',
    method: 'GET',
    headers: [] as Array<{ key: string; value: string }>,
    queryParams: [] as Array<{ key: string; value: string }>,
    bodyMode: 'kv',
    bodyParams: [] as Array<{ key: string; value: string }>,
    bodyTemplate: '',
    responsePath: '',
    paramDefs: [] as Array<{ name: string; source: 'caller' | 'system' | 'fixed'; value: string }>,
    beanName: '',
    methodName: 'execute',
  });
  const form = reactive<any>(emptyForm());
  const codeTouched = ref(false);
  const httpTab = ref('query');
  const bodyTemplateRef = ref();

  const sqlParams = computed(() => {
    const keys: string[] = [];
    const re = /(^|[^:\w]):([A-Za-z_][A-Za-z0-9_]*)/g;
    let m = re.exec(String(form.sql || ''));
    while (m) {
      keys.push(m[2]);
      m = re.exec(String(form.sql || ''));
    }
    return Array.from(new Set(keys));
  });
  const paramKeys = computed(() => {
    if (form.dsType === 'SQL_QUERY') return sqlParams.value;
    if (form.dsType === 'HTTP_API') return callerParamKeys.value;
    return [];
  });

  /** 全部已识别的入参名（URL/Query/Body/模板/请求头占位 + 入参默认值登记） */
  const declaredParamNames = computed(() => {
    if (form.dsType !== 'HTTP_API') return [];
    const keys: string[] = [];
    const re = /\$\{([A-Za-z_][A-Za-z0-9_]*)\}/g;
    [
      form.url,
      form.bodyTemplate,
      ...form.headers.map((h: any) => h.value),
      ...form.queryParams.map((p: any) => p.value),
      ...form.bodyParams.map((p: any) => p.value),
    ].forEach((t: string) => {
      let m = re.exec(String(t || ''));
      while (m) {
        keys.push(m[1]);
        m = re.exec(String(t || ''));
      }
    });
    form.paramDefs.forEach((d: any) => {
      if (d.name) keys.push(d.name);
    });
    return Array.from(new Set(keys));
  });

  /** 调用方需传值的入参（无默认值） */
  const callerParamKeys = computed(() =>
    declaredParamNames.value.filter((k) => {
      const def = form.paramDefs.find((d: any) => d.name === k && d.source !== 'caller');
      return !def;
    })
  );
  /** 已配置默认值（系统变量/固定值）的入参：试跑时后端自动填充，调用方无需传 */
  const defaultedParamKeys = computed(() =>
    declaredParamNames.value.filter((k) => {
      const def = form.paramDefs.find((d: any) => d.name === k && d.source !== 'caller');
      return !!def;
    })
  );

  /** 参数值输入框可插入的变量（入参引用 + 系统变量） */
  const insertVars = computed(() => [
    ...declaredParamNames.value.map((k) => ({ label: `入参：${k}`, value: `\${${k}}`, group: '入参引用' })),
    ...SYSTEM_VARS.map((v) => ({ label: v.label, value: v.value, group: '系统变量' })),
  ]);

  const insertIntoBodyTemplate = (token: string) => {
    if (!insertAtCursor(bodyTemplateRef.value?.textarea ?? bodyTemplateRef.value?.$el?.querySelector('textarea'), token)) {
      form.bodyTemplate = String(form.bodyTemplate || '') + token;
    }
  };

  const parseConfig = (json?: string) => {
    let cfg: any = {};
    try {
      cfg = json ? JSON.parse(json) : {};
    } catch {
      cfg = {};
    }
    form.dictType = cfg.dictType || '';
    form.sql = cfg.sql || '';
    form.singleRow = cfg.singleRow !== false;
    form.url = cfg.url || '';
    form.method = cfg.method || 'GET';
    form.headers = cfg.headers && typeof cfg.headers === 'object' ? Object.entries(cfg.headers).map(([key, value]) => ({ key, value: String(value ?? '') })) : [];
    form.queryParams = Array.isArray(cfg.queryParams) ? cfg.queryParams.map((p: any) => ({ key: String(p.key ?? ''), value: String(p.value ?? '') })) : [];
    form.bodyMode = cfg.bodyMode || 'kv';
    form.bodyParams = Array.isArray(cfg.bodyParams) ? cfg.bodyParams.map((p: any) => ({ key: String(p.key ?? ''), value: String(p.value ?? '') })) : [];
    form.bodyTemplate = cfg.bodyTemplate || '';
    form.responsePath = cfg.responsePath || '';
    form.paramDefs = cfg.paramDefaults && typeof cfg.paramDefaults === 'object'
      ? Object.entries(cfg.paramDefaults).map(([name, def]: [string, any]) => ({
          name,
          source: def && typeof def === 'object'
            ? (def.type === 'system' ? 'system' : 'fixed')
            : SYSTEM_VARS.some((v: any) => v.value === def) ? 'system' : 'fixed',
          value: def && typeof def === 'object' ? String(def.value ?? '') : String(def ?? ''),
        }))
      : [];
    form.beanName = cfg.beanName || '';
    form.methodName = cfg.methodName || 'execute';
  };

  const buildConfig = () => {
    let cfg: any = {};
    if (form.dsType === 'DICT') cfg = { dictType: form.dictType };
    if (form.dsType === 'SQL_QUERY') cfg = { sql: form.sql, singleRow: form.singleRow };
    if (form.dsType === 'HTTP_API') {
      const headers: Record<string, string> = {};
      form.headers.forEach((h: any) => {
        if (h.key) headers[h.key] = h.value;
      });
      cfg = {
        url: form.url,
        method: form.method,
        headers,
        queryParams: form.queryParams.filter((p: any) => p.key),
        bodyMode: form.bodyMode,
        bodyParams: form.bodyParams.filter((p: any) => p.key),
        bodyTemplate: form.bodyTemplate,
        responsePath: form.responsePath,
      };
      const paramDefaults: Record<string, any> = {};
      form.paramDefs.forEach((d: any) => {
        if (!d.name || d.source === 'caller') return;
        paramDefaults[d.name] = { type: d.source, value: d.value };
      });
      if (Object.keys(paramDefaults).length) cfg.paramDefaults = paramDefaults;
    }
    if (form.dsType === 'SPRING_BEAN') cfg = { beanName: form.beanName, methodName: form.methodName };
    return JSON.stringify(cfg);
  };

  const validateForm = () => {
    if (!form.dsName?.trim()) return bt('bpm.k1205');
    if (!form.dsCode?.trim()) return bt('bpm.k1206');
    if (form.dsType === 'DICT' && !form.dictType) return bt('bpm.k1275');
    if (form.dsType === 'SQL_QUERY' && !form.sql?.trim()) return bt('bpm.k1207');
    if (form.dsType === 'HTTP_API' && !form.url?.trim()) return bt('bpm.k1204');
    if (form.dsType === 'SPRING_BEAN' && (!form.beanName || !form.methodName)) return bt('bpm.k1268');
    return '';
  };

  const onNameBlur = () => {
    if (form.id || codeTouched.value || !form.dsName) return;
    form.dsCode = deriveCodeFromName(form.dsName, 'ds_');
  };
  const onCodeChange = () => {
    codeTouched.value = true;
  };
  const checkDsCodeUnique = async (code: string) => {
    try {
      const res: any = await bpmDataSourceApi.page({ page: 1, pageSize: 20, keyword: code });
      const hit = (res?.records || res?.list || []).some((d: any) => d.dsCode === code && d.id !== form.id);
      return hit ? '该编码已被其它数据源使用' : '';
    } catch {
      return '';
    }
  };
  const onTypeChange = () => {
    testOutput.value = null;
  };

  const runTest = async () => {
    const err = validateForm();
    if (err) {
      ElMessage.warning(err);
      return;
    }
    testing.value = true;
    testOutput.value = null;
    try {
      const params: Record<string, any> = {};
      paramKeys.value.forEach((k) => (params[k] = testParams[k] ?? ''));
      const res = await bpmDataSourceApi.test(form.dsType, buildConfig(), params);
      testOutput.value = typeof res === 'string' ? res : JSON.stringify(res, null, 2);
      ElMessage.success(bt('bpm.k1173'));
    } catch (e: any) {
      testOutput.value = `试跑失败：${e?.message || e}`;
    } finally {
      testing.value = false;
    }
  };

  const submit = async () => {
    const err = validateForm();
    if (err) {
      ElMessage.warning(err);
      return;
    }
    saving.value = true;
    try {
      const payload = {
        id: form.id,
        dsCode: form.dsCode,
        dsName: form.dsName,
        dsType: form.dsType,
        configJson: buildConfig(),
        remark: form.remark,
      };
      if (form.id) await bpmDataSourceApi.update(payload);
      else await bpmDataSourceApi.create(payload);
      ElMessage.success(bt('bpm.k0744'));
      emit('update:modelValue', false);
      emit('saved');
    } finally {
      saving.value = false;
    }
  };

  // 切到 GET 时 Body 参数区消失，避免 tab 停留在失效的 body 上
  watch(
    () => form.method,
    (m) => {
      if (m === 'GET' && httpTab.value === 'body') httpTab.value = 'query';
    }
  );

  watch(
    () => props.modelValue,
    (visible) => {
      if (!visible) return;
      Object.assign(form, emptyForm());
      testOutput.value = null;
      codeTouched.value = false;
      httpTab.value = 'query';
      Object.keys(testParams).forEach((k) => delete testParams[k]);
      if (props.row) {
        form.id = props.row.id;
        form.dsCode = props.row.dsCode || '';
        form.dsName = props.row.dsName || '';
        form.dsType = props.row.dsType || 'DICT';
        form.remark = props.row.remark || '';
        parseConfig(props.row.configJson);
      } else {
        form.dsCode = generateCode('ds');
      }
      if (!dictTypes.value.length) {
        dictApi.dictListParentApi().then((list: any[]) => (dictTypes.value = list || [])).catch(() => {});
      }
    },
    { immediate: true }
  );
</script>
