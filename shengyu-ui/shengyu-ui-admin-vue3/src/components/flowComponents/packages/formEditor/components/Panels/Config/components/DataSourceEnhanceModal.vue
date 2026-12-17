<template>
  <el-drawer
    v-model="drawerVisible"
    :size="isFullscreen ? '100%' : '76%'"
    append-to-body
    destroy-on-close
  >
    <template #header>
      <div class="flex items-center justify-between pr-4">
        <div class="flex items-center gap-1.5">
          <span class="text-base font-semibold text-slate-800">表单数据联动与 JS 增强</span>
          <FieldHelpTip content="可配置表单加载或字段变更时自动调用数据源并回填字段；复杂定制可使用安全沙箱 JS 增强。" />
        </div>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <el-tabs v-model="activeTab">
      <!-- Tab 1: 表单数据联动 -->
      <el-tab-pane label="表单数据联动" name="dataSources">
        <div class="mb-4 flex items-center justify-between rounded-lg bg-slate-50 px-3.5 py-2.5 border border-slate-200/80">
          <span class="text-xs text-slate-600">
            在表单加载或指定字段变更时自动调用动态数据源，并将返回值可视化回填至表单字段。
          </span>
          <el-button type="primary" size="small" :icon="Plus" @click="addDataSourceRule">新增联动规则</el-button>
        </div>

        <el-empty v-if="!localDataSources.length" description="暂无数据联动规则，点击右上角「新增联动规则」开始配置" :image-size="72" />
        <div v-else class="space-y-3.5">
          <div
            v-for="(rule, idx) in localDataSources"
            :key="rule.id || idx"
            class="rounded-lg border border-slate-200 bg-slate-50/60 p-4 space-y-3"
          >
            <div class="flex items-center justify-between border-b border-slate-200/70 pb-2">
              <span class="text-sm font-semibold text-slate-700">联动规则 #{{ idx + 1 }}</span>
              <el-button link type="danger" :icon="Delete" @click="localDataSources.splice(idx, 1)">删除</el-button>
            </div>
            <el-row :gutter="16">
              <el-col :span="8">
                <el-form-item label="绑定数据源" label-position="top">
                  <el-select v-model="rule.dsCode" filterable placeholder="选择数据源" style="width: 100%">
                    <el-option
                      v-for="ds in simpleDsList"
                      :key="ds.dsCode"
                      :label="`${ds.dsName} (${ds.dsCode})`"
                      :value="ds.dsCode"
                    />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="8">
                <el-form-item label="触发时机" label-position="top">
                  <el-select v-model="rule.trigger" style="width: 100%">
                    <el-option label="表单加载时 (onLoad)" value="onLoad" />
                    <el-option label="字段变更时 (onFieldChange)" value="onFieldChange" />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="8">
                <el-form-item v-if="rule.trigger === 'onFieldChange'" label="监听字段" label-position="top">
                  <el-select v-model="rule.watchFields" multiple filterable placeholder="选择触发字段" style="width: 100%">
                    <el-option v-for="f in formFields" :key="f.key" :label="`${f.label} (${f.key})`" :value="f.key" />
                  </el-select>
                </el-form-item>
              </el-col>
            </el-row>

            <!-- 可视化入参/出参映射 -->
            <el-row :gutter="16">
              <el-col :span="12">
                <div class="rounded border border-slate-200 bg-white p-3 space-y-2">
                  <div class="flex items-center justify-between">
                    <span class="inline-flex items-center gap-1 text-xs font-medium text-slate-700">
                      <span>入参映射（传给数据源）</span>
                      <FieldHelpTip content="将当前表单字段、当前登录人信息或固定值映射为数据源的查询参数。" />
                    </span>
                    <el-button link type="primary" size="small" :icon="Plus" @click="rule.paramRows.push({ targetKey: '', sourceType: 'form', sourceValue: '' })">添加</el-button>
                  </div>
                  <div v-if="!rule.paramRows.length" class="text-xs text-slate-400 py-1">无需入参，或点击右上角「添加」</div>
                  <div v-for="(p, pIdx) in rule.paramRows" :key="pIdx" class="flex items-center gap-1.5">
                    <el-input v-model="p.targetKey" placeholder="参数名" size="small" style="width: 115px" />
                    <span class="text-slate-400">←</span>
                    <el-select v-model="p.sourceType" size="small" style="width: 96px" @change="p.sourceValue = ''">
                      <el-option label="表单字段" value="form" />
                      <el-option label="系统变量" value="system" />
                      <el-option label="固定值" value="fixed" />
                    </el-select>
                    <el-select
                      v-if="p.sourceType === 'form'"
                      v-model="p.sourceValue"
                      filterable
                      allow-create
                      default-first-option
                      placeholder="选字段或自填"
                      size="small"
                      class="flex-1"
                    >
                      <el-option v-for="f in formFields" :key="f.key" :label="`${f.label} (${f.key})`" :value="f.key" />
                    </el-select>
                    <el-select v-else-if="p.sourceType === 'system'" v-model="p.sourceValue" placeholder="系统变量" size="small" class="flex-1">
                      <el-option label="当前用户ID (${user.id})" value="${user.id}" />
                      <el-option label="当前用户姓名 (${user.nickname})" value="${user.nickname}" />
                      <el-option label="当前部门ID (${user.deptId})" value="${user.deptId}" />
                    </el-select>
                    <el-input v-else v-model="p.sourceValue" placeholder="固定值" size="small" class="flex-1" />
                    <el-button link type="danger" size="small" :icon="Delete" @click="rule.paramRows.splice(pIdx, 1)" />
                  </div>
                </div>
              </el-col>

              <el-col :span="12">
                <div class="rounded border border-slate-200 bg-white p-3 space-y-2">
                  <div class="flex items-center justify-between">
                    <span class="inline-flex items-center gap-1 text-xs font-medium text-slate-700">
                      <span>出参回填（写回表单字段）</span>
                      <FieldHelpTip content="将数据源返回的 JSON 字段值自动回填到指定表单字段中。" />
                    </span>
                    <el-button link type="primary" size="small" :icon="Plus" @click="rule.resultRows.push({ sourceKey: '', targetField: '' })">添加</el-button>
                  </div>
                  <div v-if="!rule.resultRows.length" class="text-xs text-slate-400 py-1">暂未配置回填，点击右上角「添加」</div>
                  <div v-for="(r, rIdx) in rule.resultRows" :key="rIdx" class="flex items-center gap-1.5">
                    <el-input v-model="r.sourceKey" placeholder="返回字段名(如 availableDays)" size="small" style="width: 165px" />
                    <span class="text-slate-400">→</span>
                    <el-select
                      v-model="r.targetField"
                      filterable
                      allow-create
                      default-first-option
                      placeholder="选择回填字段或自填"
                      size="small"
                      class="flex-1"
                    >
                      <el-option v-for="f in formFields" :key="f.key" :label="`${f.label} (${f.key})`" :value="f.key" />
                    </el-select>
                    <el-button link type="danger" size="small" :icon="Delete" @click="rule.resultRows.splice(rIdx, 1)" />
                  </div>
                </div>
              </el-col>
            </el-row>
          </div>
        </div>
      </el-tab-pane>

      <!-- Tab 2: JS 增强沙箱 -->
      <el-tab-pane label="JS 增强脚本" name="jsEnhance">
        <div class="mb-3 flex items-center justify-between rounded-lg bg-indigo-50/70 px-3.5 py-2.5 text-xs text-indigo-700">
          <div>
            <span>安全沙箱上下文 <code>ctx</code>：</span>
            <code>ctx.getValue(key)</code>、<code>ctx.setValue(key, val)</code>、<code>ctx.setFieldState(key, state)</code>、<code>ctx.callDataSource(dsCode, params)</code>、<code>ctx.message</code>、<code>ctx.dayjs</code>
          </div>
          <el-switch v-model="localJsEnhance.enabled" active-text="启用" inactive-text="停用" />
        </div>

        <el-form label-position="top">
          <el-form-item label="onFormLoad(ctx) — 表单加载完成后执行">
            <el-input
              v-model="localJsEnhance.onFormLoad"
              type="textarea"
              :rows="4"
              class="font-mono"
              placeholder="// 示例：&#10;// const res = await ctx.callDataSource('hr_leave_balance', { userId: ctx.user.id });&#10;// ctx.setValue('balanceDays', res?.availableDays ?? 0);"
            />
          </el-form-item>
          <el-form-item label="onFieldChange(fieldKey, newVal, oldVal, ctx) — 任意字段变更时执行">
            <el-input
              v-model="localJsEnhance.onFieldChange"
              type="textarea"
              :rows="4"
              class="font-mono"
              placeholder="// 示例：&#10;// if (fieldKey === 'leaveType' && newVal === 'sick') {&#10;//   ctx.setFieldState('proofFile', { visible: true, required: true });&#10;// }"
            />
          </el-form-item>
          <el-form-item label="beforeSubmit(ctx) — 提交前校验（返回 false 或 throw new Error('原因') 可阻断提交）">
            <el-input
              v-model="localJsEnhance.beforeSubmit"
              type="textarea"
              :rows="4"
              class="font-mono"
              placeholder="// 示例：&#10;// if (Number(ctx.getValue('applyDays')) > Number(ctx.getValue('balanceDays'))) {&#10;//   throw new Error('请假天数不能超过可用余额');&#10;// }"
            />
          </el-form-item>
        </el-form>
      </el-tab-pane>

      <!-- Tab 3: 动态数据源注册中心 -->
      <el-tab-pane label="数据源注册中心" name="registry">
        <div class="mb-3 flex items-center justify-between">
          <span class="text-xs text-slate-500">统一管理租户级动态数据源（Bean / HTTP / 只读 SQL / 字典），供表单与流程共享。</span>
          <el-button type="primary" size="small" :icon="Plus" @click="openDsForm()">新增数据源</el-button>
        </div>

        <el-table v-loading="dsLoading" :data="simpleDsList" border size="small" max-height="380">
          <el-table-column prop="dsCode" label="编码" min-width="140" />
          <el-table-column prop="dsName" label="名称" min-width="140" />
          <el-table-column prop="dsType" label="类型" width="120" />
          <el-table-column prop="remark" label="说明" min-width="160" show-overflow-tooltip />
          <el-table-column label="操作" width="160" align="center">
            <template #default="{ row }">
              <el-button link type="primary" size="small" @click="openDsForm(row)">编辑</el-button>
              <el-button link type="success" size="small" @click="quickTestDs(row)">试跑</el-button>
              <el-button link type="danger" size="small" @click="deleteDs(row.id)">删除</el-button>
            </template>
          </el-table-column>
        </el-table>

        <div v-if="testOutput !== null" class="mt-3 rounded-lg border border-slate-200 bg-slate-900 p-3 text-xs text-emerald-300">
          <div class="mb-1 flex items-center justify-between text-slate-400">
            <span>试跑返回结果</span>
            <el-button link size="small" @click="testOutput = null">清空</el-button>
          </div>
          <pre class="m-0 max-h-40 overflow-auto whitespace-pre-wrap">{{ testOutput }}</pre>
        </div>
      </el-tab-pane>
    </el-tabs>

    <template #footer>
      <el-button @click="drawerVisible = false">取消</el-button>
      <el-button type="primary" @click="saveFormEnhance">保存配置</el-button>
    </template>

    <!-- 数据源编辑弹窗 -->
    <el-dialog v-model="dsDialogVisible" :fullscreen="dsFullscreen" width="600px" append-to-body>
      <template #header>
        <div class="flex items-center justify-between pr-6">
          <span class="text-base font-semibold text-slate-800">{{ dsForm.id ? '编辑数据源' : '新增数据源' }}</span>
          <WindowZoomToggle v-model="dsFullscreen" />
        </div>
      </template>
      <el-form :model="dsForm" label-width="105px">
        <el-form-item label="数据源编码" required>
          <el-input v-model="dsForm.dsCode" placeholder="如 hr_leave_balance" />
        </el-form-item>
        <el-form-item label="数据源名称" required>
          <el-input v-model="dsForm.dsName" placeholder="如 查询员工假期余额" />
        </el-form-item>
        <el-form-item label="数据源类型" required>
          <el-select v-model="dsForm.dsType" style="width: 100%">
            <el-option label="字典数据 (DICT)" value="DICT" />
            <el-option label="只读 SQL (SQL_QUERY)" value="SQL_QUERY" />
            <el-option label="HTTP 接口 (HTTP_API)" value="HTTP_API" />
            <el-option label="Spring Bean (SPRING_BEAN)" value="SPRING_BEAN" />
          </el-select>
        </el-form-item>
        <el-form-item label="配置 JSON" required>
          <el-input
            v-model="dsForm.configJson"
            type="textarea"
            :rows="4"
            placeholder='DICT: {"dictType":"bpm_leave_type"} | SQL_QUERY: {"sql":"SELECT ... WHERE id=:userId","singleRow":true}'
          />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="dsForm.remark" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="quickTestDs(dsForm)">在线试跑</el-button>
        <el-button @click="dsDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="submitDsForm">保存</el-button>
      </template>
    </el-dialog>
  </el-drawer>
</template>

<script setup lang="ts">
  import { computed, inject, reactive, ref } from 'vue';
  import { Delete, Plus } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import bpmDataSourceApi, { type BpmDataSourceVO } from '@/api/bpm/datasource';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import FieldHelpTip from '@/components/flowComponents/scWorkflow/components/FieldHelpTip.vue';

  const ER: any = inject('Everright');

  const isFullscreen = ref(false);
  const dsFullscreen = ref(false);
  const drawerVisible = ref(false);
  const activeTab = ref('dataSources');
  const dsLoading = ref(false);
  const simpleDsList = ref<any[]>([]);
  const testOutput = ref<string | null>(null);

  const localDataSources = ref<any[]>([]);
  const localJsEnhance = reactive({
    enabled: false,
    onFormLoad: '',
    onFieldChange: '',
    beforeSubmit: '',
  });

  const dsDialogVisible = ref(false);
  const dsForm = reactive<BpmDataSourceVO>({
    dsCode: '',
    dsName: '',
    dsType: 'DICT',
    configJson: '{"dictType": ""}',
    remark: '',
  });

  const formFields = computed(() =>
    (ER?.state?.fields || []).map((f: any) => ({
      key: f.key || f.id,
      label: f.label || f.key,
    }))
  );

  const loadDataSources = async () => {
    dsLoading.value = true;
    try {
      const res: any = await bpmDataSourceApi.simpleList();
      simpleDsList.value = res || [];
    } catch {
      simpleDsList.value = [];
    } finally {
      dsLoading.value = false;
    }
  };

  const paramObjToRows = (obj: Record<string, any> = {}) => {
    return Object.entries(obj).map(([targetKey, rawVal]) => {
      const str = String(rawVal ?? '');
      const formMatch = str.match(/^\$\{form\.([^}]+)\}$/);
      if (formMatch) {
        return { targetKey, sourceType: 'form', sourceValue: formMatch[1] };
      }
      if (str.startsWith('${user.')) {
        return { targetKey, sourceType: 'system', sourceValue: str };
      }
      return { targetKey, sourceType: 'fixed', sourceValue: str };
    });
  };

  const resultObjToRows = (obj: Record<string, any> = {}) => {
    return Object.entries(obj).map(([sourceKey, targetField]) => ({
      sourceKey,
      targetField: String(targetField ?? ''),
    }));
  };

  const open = (tab = 'dataSources') => {
    activeTab.value = tab;
    drawerVisible.value = true;
    localDataSources.value = (ER?.state?.dataSources || []).map((r: any) => ({
      ...r,
      watchFields: Array.isArray(r.watchFields) ? [...r.watchFields] : [],
      paramRows: paramObjToRows(r.paramMapping || {}),
      resultRows: resultObjToRows(r.resultMapping || {}),
    }));
    const js = ER?.state?.jsEnhance || {};
    localJsEnhance.enabled = Boolean(js.enabled);
    localJsEnhance.onFormLoad = js.onFormLoad || '';
    localJsEnhance.onFieldChange = js.onFieldChange || '';
    localJsEnhance.beforeSubmit = js.beforeSubmit || '';
    loadDataSources();
  };

  const addDataSourceRule = () => {
    localDataSources.value.push({
      id: `ds_rule_${Date.now()}`,
      dsCode: '',
      trigger: 'onFieldChange',
      watchFields: [],
      paramRows: [],
      resultRows: [],
    });
  };

  const saveFormEnhance = () => {
    if (!ER?.state) return;
    ER.state.dataSources = localDataSources.value.map((r) => {
      const paramMapping: Record<string, string> = {};
      (r.paramRows || []).forEach((p: any) => {
        if (!p.targetKey) return;
        if (p.sourceType === 'form' && p.sourceValue) {
          paramMapping[p.targetKey] = `\${form.${p.sourceValue}}`;
        } else {
          paramMapping[p.targetKey] = p.sourceValue ?? '';
        }
      });
      const resultMapping: Record<string, string> = {};
      (r.resultRows || []).forEach((res: any) => {
        if (res.sourceKey && res.targetField) {
          resultMapping[res.sourceKey] = res.targetField;
        }
      });
      return {
        id: r.id,
        dsCode: r.dsCode,
        trigger: r.trigger || 'onLoad',
        watchFields: r.watchFields || [],
        paramMapping,
        resultMapping,
      };
    });
    ER.state.jsEnhance = {
      enabled: localJsEnhance.enabled,
      onFormLoad: localJsEnhance.onFormLoad,
      onFieldChange: localJsEnhance.onFieldChange,
      beforeSubmit: localJsEnhance.beforeSubmit,
    };
    ElMessage.success('已保存数据联动与 JS 增强配置');
    drawerVisible.value = false;
  };

  const openDsForm = (row?: any) => {
    if (row) {
      Object.assign(dsForm, row);
    } else {
      Object.assign(dsForm, {
        id: undefined,
        dsCode: '',
        dsName: '',
        dsType: 'DICT',
        configJson: '{"dictType": ""}',
        remark: '',
      });
    }
    dsDialogVisible.value = true;
  };

  const submitDsForm = async () => {
    if (!dsForm.dsCode || !dsForm.dsName) {
      ElMessage.warning('请填写数据源编码与名称');
      return;
    }
    if (dsForm.id) {
      await bpmDataSourceApi.update({ ...dsForm });
    } else {
      await bpmDataSourceApi.create({ ...dsForm });
    }
    ElMessage.success('数据源保存成功');
    dsDialogVisible.value = false;
    loadDataSources();
  };

  const deleteDs = async (id: number) => {
    await bpmDataSourceApi.delete(id);
    ElMessage.success('已删除');
    loadDataSources();
  };

  const quickTestDs = async (row: any) => {
    try {
      const res = await bpmDataSourceApi.test(row.dsType, row.configJson, {});
      testOutput.value = JSON.stringify(res, null, 2);
      ElMessage.success('试跑成功');
    } catch (e: any) {
      testOutput.value = `试跑失败: ${e?.message || e}`;
    }
  };

  defineExpose({ open });
</script>
