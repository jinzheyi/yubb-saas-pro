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
          <FieldHelpTip content="可配置表单加载或字段变更时自动调用数据源并回填字段；复杂定制可由管理员使用「脚本扩展」（已屏蔽 window/fetch 等宿主对象）。" />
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
                      <FieldHelpTip :content="CODE_FIELD_HELP.paramKey" />
                    </span>
                  </div>
                  <ParamMappingEditor
                    v-model="rule.paramRows"
                    :form-structure="erFormStructure"
                    :param-options="dsParamOptions(rule.dsCode)"
                    :param-help="CODE_FIELD_HELP.paramKey"
                    :system-vars="ER_SYSTEM_VARS"
                    size="small"
                    add-text="添加入参"
                    empty-text="无需入参，或点击「添加入参」"
                  />
                </div>
              </el-col>

              <el-col :span="12">
                <div class="rounded border border-slate-200 bg-white p-3 space-y-2">
                  <div class="flex items-center justify-between">
                    <span class="inline-flex items-center gap-1 text-xs font-medium text-slate-700">
                      <span>出参回填（写回表单字段）</span>
                      <FieldHelpTip content="将数据源返回的 JSON 字段值自动回填到指定表单字段中。" />
                    </span>
                  </div>
                  <OutputMappingEditor
                    v-model="rule.resultRows"
                    :form-structure="erFormStructure"
                    size="small"
                    add-text="添加回填"
                    empty-text="暂未配置回填，点击「添加回填」"
                  />
                </div>
              </el-col>
            </el-row>
          </div>
        </div>
      </el-tab-pane>

      <!-- Tab 2: JS 增强沙箱 -->
      <el-tab-pane label="脚本扩展（管理员）" name="jsEnhance">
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
          <span class="text-xs text-slate-500">统一管理租户级动态数据源（字典 / 只读 SQL / HTTP 接口 / 后端服务），供表单与流程共用。</span>
          <el-button type="primary" size="small" :icon="Plus" @click="openDsForm()">新增数据源</el-button>
        </div>

        <el-table v-loading="dsLoading" :data="simpleDsList" border size="small" max-height="380">
          <el-table-column prop="dsName" label="名称" min-width="150" />
          <el-table-column prop="dsCode" label="编码" min-width="150" />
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

    <!-- 数据源编辑弹窗（与「流程模型管理 - 数据源」共用同一组件） -->
    <DataSourceEditDialog v-model="dsDialogVisible" :row="editingDsRow" @saved="loadDataSources" />
  </el-drawer>
</template>

<script setup lang="ts">
  import { computed, inject, reactive, ref } from 'vue';
  import { Delete, Plus } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import FieldHelpTip from '@/components/flowComponents/scWorkflow/components/FieldHelpTip.vue';
  import ParamMappingEditor from '@/components/flowComponents/scWorkflow/components/ParamMappingEditor.vue';
  import OutputMappingEditor from '@/components/flowComponents/scWorkflow/components/OutputMappingEditor.vue';
  import DataSourceEditDialog from '@/components/flowComponents/scWorkflow/components/DataSourceEditDialog.vue';
  import { CODE_FIELD_HELP, extractDataSourceParams } from '@/components/flowComponents/scWorkflow/utils/codeField.js';

  const ER: any = inject('Everright');

  /** 表单联动的系统变量（保存时以 ${user.xxx} 形式写入 paramMapping） */
  const ER_SYSTEM_VARS = [
    { label: '当前用户ID', value: '${user.id}' },
    { label: '当前用户姓名', value: '${user.nickname}' },
    { label: '当前部门ID', value: '${user.deptId}' },
  ];

  const isFullscreen = ref(false);
  const drawerVisible = ref(false);
  const activeTab = ref('dataSources');
  const dsLoading = ref(false);
  const simpleDsList = ref<any[]>([]);
  const testOutput = ref<string | null>(null);
  const dsDialogVisible = ref(false);
  const editingDsRow = ref<any>(null);

  const localDataSources = ref<any[]>([]);
  const localJsEnhance = reactive({
    enabled: false,
    onFormLoad: '',
    onFieldChange: '',
    beforeSubmit: '',
  });

  const formFields = computed(() =>
    (ER?.state?.fields || []).map((f: any) => ({
      key: f.key || f.id,
      label: f.label || f.key,
    }))
  );

  /** FlowFieldSelect 需要表单结构：用字段列表拼一个最小结构（fields 列表） */
  const erFormStructure = computed(() => ({
    fields: (ER?.state?.fields || []).map((f: any) => ({ key: f.key || f.id, label: f.label || f.key, type: f.type })),
  }));

  const dsParamOptions = (dsCode?: string) =>
    extractDataSourceParams((simpleDsList.value || []).find((d) => d.dsCode === dsCode));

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

  /** 旧格式 {参数名: "${form.key}" | "${user.id}" | 固定值"} → 统一映射行 */
  const paramObjToRows = (obj: Record<string, any> = {}) => {
    return Object.entries(obj).map(([targetKey, rawVal]) => {
      const str = String(rawVal ?? '');
      const formMatch = str.match(/^\$\{form\.([^}]+)\}$/);
      if (formMatch) {
        return { targetKey, sourceType: 'formField', sourceValue: formMatch[1] };
      }
      if (str.startsWith('${user.')) {
        return { targetKey, sourceType: 'systemVar', sourceValue: str };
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
        if (p.sourceType === 'formField' && p.sourceValue) {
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
    editingDsRow.value = row || null;
    dsDialogVisible.value = true;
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
