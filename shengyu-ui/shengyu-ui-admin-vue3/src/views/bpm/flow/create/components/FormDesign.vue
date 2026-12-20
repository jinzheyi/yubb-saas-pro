<script setup name="FormDesign">
  import { computed, onMounted, reactive, ref } from 'vue';
  import { erFormEditor } from '@/components/flowComponents/packages/formEditor';
  import useFlowStore from '@/store/modules/flow';
  import { storeToRefs } from 'pinia';
  import { getUploadUrl } from '@/utils/upload';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import formtemplate from '@/api/bpm/formtemplate';
  import formCategoryApi from '@/api/bpm/formcategory';
  import FieldHelpTip from '@/components/flowComponents/scWorkflow/components/FieldHelpTip.vue';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import { extractFormFieldGroups } from '@/components/flowComponents/scWorkflow/utils/formFields';

  const flowStore = useFlowStore();
  const { processForm, modelContent, processSetting } = storeToRefs(flowStore);
  const EReditorRef = ref();
  const uploadFileApi = ref(getUploadUrl());

  // 统计当前表单字段数
  const formStats = computed(() => {
    try {
      const parsed = processForm.value ? JSON.parse(processForm.value) : {};
      const groups = extractFormFieldGroups(parsed?.formStructure, {
        includeSubformCols: true,
        includeSubformContainers: true,
        includeSystemVars: false,
      });
      const mainCount = groups.find((g) => g.label === '主表单字段')?.options?.length || 0;
      const subCount = groups.filter((g) => g.label.startsWith('明细表：')).length;
      return { mainCount, subCount };
    } catch {
      return { mainCount: 0, subCount: 0 };
    }
  });

  // 保存当前的表单数据 processForm.value = '{formStructure: 表单结构值, formData: {}}
  const exportJsonEv = () => {
    const formStructure = EReditorRef.value?.getData?.() || {};
    const finallyForm = { formStructure, formData: {} };
    processForm.value = JSON.stringify(finallyForm);
  };

  const handleListener = (obj) => {
    if (obj?.type === 'save') {
      exportJsonEv();
      ElMessage.success('表单结构已保存并同步至流程设计器（条件分支、审批矩阵与前后置处理器已可读取最新字段）');
    }
  };

  const syncToFlow = () => {
    exportJsonEv();
    ElMessage.success('已同步最新表单字段至流程设计器');
  };

  const validate = () => {
    exportJsonEv();
    return new Promise((resolve, reject) => {
      const formStructure = EReditorRef.value.getData();
      const fields = formStructure?.fields || [];
      if (fields.length) {
        resolve(true);
      } else {
        reject(false);
      }
    });
  };

  const updateCompInfo = () => {
    if (processForm.value) {
      EReditorRef.value?.handleOperation(2);
      try {
        const { formStructure } = JSON.parse(processForm.value);
        EReditorRef.value.setData(formStructure || {});
      } catch {
        // ignore
      }
    }
  };

  // ==================== 1. 从模板库导入 ====================
  const importDialogVisible = ref(false);
  const importFullscreen = ref(false);
  const templateLoading = ref(false);
  const templateKeyword = ref('');
  const templateList = ref([]);

  const openImportDialog = async () => {
    importDialogVisible.value = true;
    await loadTemplates();
  };

  const loadTemplates = async () => {
    templateLoading.value = true;
    try {
      const res = await formtemplate.formTemplateSimpleListApi({
        page: 1,
        pageSize: 50,
        data: {
          name: templateKeyword.value || undefined,
          type: 0,
        },
      });
      templateList.value = res?.records || res?.list || (Array.isArray(res) ? res : []);
    } finally {
      templateLoading.value = false;
    }
  };

  const applyTemplate = async (row) => {
    const current = EReditorRef.value?.getData?.();
    if (current?.fields?.length) {
      await ElMessageBox.confirm(
        `导入模板「${row.name}」将替换当前画布中的表单内容，是否继续？`,
        '导入确认',
        { type: 'warning' }
      );
    }
    const detail = await formtemplate.formTemplateDetailApi(row.id);
    if (!detail?.content) {
      ElMessage.warning('该模板暂无表单设计内容');
      return;
    }
    const structure = JSON.parse(detail.content);
    EReditorRef.value?.handleOperation(2);
    EReditorRef.value?.setData(structure);
    exportJsonEv();
    importDialogVisible.value = false;
    ElMessage.success(`已成功导入模板「${row.name}」并同步至流程设计器`);
  };

  // ==================== 2. 保存为模板 ====================
  const saveTplVisible = ref(false);
  const saveTplLoading = ref(false);
  const categoryOptions = ref([]);
  const saveTplForm = reactive({ name: '', categoryId: '', remark: '' });

  const openSaveTemplateDialog = async () => {
    const data = EReditorRef.value?.getData?.();
    if (!data?.fields?.length) {
      ElMessage.warning('请先设计至少一个表单字段后再保存为模板');
      return;
    }
    saveTplForm.name = '';
    saveTplForm.remark = '';
    saveTplVisible.value = true;
    try {
      const cats = await formCategoryApi.formCategoryListAllApi?.({});
      categoryOptions.value = Array.isArray(cats) ? cats : cats?.records || [];
    } catch {
      categoryOptions.value = [];
    }
  };

  const submitSaveTemplate = async () => {
    if (!saveTplForm.name?.trim()) {
      ElMessage.warning('请填写模板名称');
      return;
    }
    saveTplLoading.value = true;
    try {
      const formStructure = EReditorRef.value.getData();
      await formtemplate.formTemplateAddOrEditSaveApi({
        name: saveTplForm.name.trim(),
        categoryId: saveTplForm.categoryId || undefined,
        remark: saveTplForm.remark,
        type: 0,
        status: 1,
        content: JSON.stringify(formStructure),
      });
      ElMessage.success('已保存至「表单模板库」，后续可在其他流程中直接导入复用');
      saveTplVisible.value = false;
    } finally {
      saveTplLoading.value = false;
    }
  };

  // ==================== 3. 字段与流程引用总览 ====================
  const fieldRefVisible = ref(false);
  const fieldRefFullscreen = ref(false);
  const fieldRefRows = ref([]);

  const scanNodeFieldRefs = (node, refMap) => {
    if (!node) return;
    const addRef = (key, label) => {
      if (!key) return;
      if (!refMap.has(key)) refMap.set(key, new Set());
      refMap.get(key).add(label);
    };
    // 条件分支
    if (Array.isArray(node.conditionList)) {
      node.conditionList.forEach((group) => {
        (Array.isArray(group) ? group : [group]).forEach((c) => {
          if (c?.field) addRef(c.field, `条件分支：${node.nodeName}`);
        });
      });
    }
    // 审批矩阵输入映射
    const matrixCfg = node.extendConfig?.matrixConfig;
    if (matrixCfg?.inputMapping) {
      Object.values(matrixCfg.inputMapping).forEach((fKey) => addRef(fKey, `审批矩阵：${node.nodeName}`));
    }
    // 前后置处理器条件与参数映射
    [...(node.extendConfig?.preHandlers || []), ...(node.extendConfig?.postHandlers || [])].forEach((h) => {
      (h.conditions || []).forEach((c) => addRef(c.field, `节点处理器：${node.nodeName}`));
      (h.paramMappings || []).forEach((p) => {
        if (p.sourceType === 'formField') addRef(p.sourceValue, `节点处理器：${node.nodeName}`);
      });
      (h.fieldAssignments || []).forEach((a) => {
        addRef(a.targetField, `节点赋值：${node.nodeName}`);
        if (a.sourceType === 'formField') addRef(a.sourceValue, `节点赋值：${node.nodeName}`);
      });
    });
    // 触发器参数映射
    const triggerCfg = node.extendConfig?.triggerConfig;
    if (triggerCfg?.paramMappings) {
      triggerCfg.paramMappings.forEach((p) => {
        if (p && p.sourceType === 'formField') addRef(p.sourceValue, `触发器：${node.nodeName}`);
      });
    }
    // 子流程输入/输出映射
    const subCfg = node.extendConfig?.subProcessConfig;
    if (subCfg) {
      (subCfg.inputMappings || []).forEach((m) => addRef(m.sourceFieldKey, `子流程：${node.nodeName}`));
      (subCfg.outputMappings || []).forEach((m) => addRef(m.targetFieldKey, `子流程：${node.nodeName}`));
    }
    if (node.childNode) scanNodeFieldRefs(node.childNode, refMap);
    (node.conditionNodes || []).forEach((cn) => scanNodeFieldRefs(cn, refMap));
    (node.parallelNodes || []).forEach((pn) => scanNodeFieldRefs(pn, refMap));
    (node.inclusiveNodes || []).forEach((inNode) => scanNodeFieldRefs(inNode, refMap));
    (node.routeNodes || []).forEach((rn) => {
      // 路由分支的条件挂在 routeNodes 上
      if (Array.isArray(rn?.conditionList)) {
        rn.conditionList.forEach((group) => {
          (Array.isArray(group) ? group : [group]).forEach((c) => {
            if (c?.field) addRef(c.field, `路由分支：${node.nodeName}`);
          });
        });
      }
      scanNodeFieldRefs(rn, refMap);
    });
  };

  const openFieldRefOverview = () => {
    exportJsonEv();
    const parsed = processForm.value ? JSON.parse(processForm.value) : {};
    const groups = extractFormFieldGroups(parsed?.formStructure, {
      includeSubformCols: true,
      includeSubformContainers: false,
      includeSystemVars: false,
    });

    const refMap = new Map();
    try {
      const rootNode = modelContent.value ? JSON.parse(modelContent.value) : null;
      scanNodeFieldRefs(rootNode, refMap);
    } catch {
      // ignore
    }
    const hooks = processSetting.value?.lifecycleHooks || {};
    Object.entries(hooks).forEach(([phase, list]) => {
      if (!Array.isArray(list)) return;
      list.forEach((h) => {
        (h.conditions || []).forEach((c) => {
          if (c.field) {
            if (!refMap.has(c.field)) refMap.set(c.field, new Set());
            refMap.get(c.field).add(`全局联动(${phase})`);
          }
        });
      });
    });

    const rows = [];
    groups.forEach((g) => {
      (g.options || []).forEach((opt) => {
        const refs = Array.from(refMap.get(opt.key) || []);
        rows.push({
          group: g.label,
          label: opt.label,
          key: opt.key,
          type: opt.type,
          refs,
        });
      });
    });
    fieldRefRows.value = rows;
    fieldRefVisible.value = true;
  };

  onMounted(() => {
    updateCompInfo();
  });

  defineExpose({
    exportJsonEv,
    validate,
    updateCompInfo,
  });
</script>

<template>
  <div class="form-design-wrap">
    <!-- 顶部协同工具栏 -->
    <div class="mb-2.5 flex flex-wrap items-center justify-between gap-2 rounded-lg border border-slate-200 bg-white px-4 py-2.5 shadow-sm">
      <div class="flex items-center gap-2.5">
        <span class="text-sm font-semibold text-slate-800">流程表单设计器</span>
        <FieldHelpTip content="建议为关键业务字段设置易读的英文标识（如 leave_type、total_amount），流程条件分支、审批矩阵与多情况联动均可直接读取。" />
        <el-tag size="small" type="info" effect="plain">
          主表 {{ formStats.mainCount }} 个字段 · 明细表 {{ formStats.subCount }} 个
        </el-tag>
      </div>
      <div class="flex items-center gap-2">
        <el-button size="small" plain @click="openImportDialog">从模板库导入</el-button>
        <el-button size="small" plain @click="openSaveTemplateDialog">另存为模板</el-button>
        <el-button size="small" plain type="warning" @click="openFieldRefOverview">字段与流程引用总览</el-button>
        <el-button size="small" type="primary" @click="syncToFlow">同步至流程设计器</el-button>
      </div>
    </div>

    <er-form-editor ref="EReditorRef" :is-show-i18n="false" :fileUploadURI="uploadFileApi" @listener="handleListener" />

    <!-- 从模板库导入弹窗 -->
    <el-dialog v-model="importDialogVisible" :fullscreen="importFullscreen" width="760px" append-to-body>
      <template #header>
        <div class="flex items-center justify-between pr-6">
          <span class="text-base font-semibold text-slate-800">从表单模板库导入</span>
          <WindowZoomToggle v-model="importFullscreen" />
        </div>
      </template>
      <div class="mb-3 flex items-center gap-2">
        <el-input v-model="templateKeyword" placeholder="搜索模板名称..." clearable style="width: 260px" @keyup.enter="loadTemplates" />
        <el-button type="primary" plain @click="loadTemplates">查询</el-button>
      </div>
      <el-table v-loading="templateLoading" :data="templateList" border stripe max-height="420">
        <el-table-column prop="name" label="模板名称" min-width="180" />
        <el-table-column prop="remark" label="说明" min-width="180" show-overflow-tooltip />
        <el-table-column label="操作" width="120" align="center">
          <template #default="{ row }">
            <el-button type="primary" link size="small" @click="applyTemplate(row)">导入使用</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-dialog>

    <!-- 另存为模板弹窗 -->
    <el-dialog v-model="saveTplVisible" title="另存为可复用表单模板" width="480px" append-to-body>
      <el-form :model="saveTplForm" label-width="90px">
        <el-form-item label="模板名称" required>
          <el-input v-model="saveTplForm.name" placeholder="如：标准费用报销单" />
        </el-form-item>
        <el-form-item v-if="categoryOptions.length" label="模板分类">
          <el-select v-model="saveTplForm.categoryId" clearable placeholder="选择分类" style="width: 100%">
            <el-option v-for="c in categoryOptions" :key="c.id" :label="c.name" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="备注说明">
          <el-input v-model="saveTplForm.remark" type="textarea" :rows="2" placeholder="可选，说明模板适用场景" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="saveTplVisible = false">取消</el-button>
        <el-button type="primary" :loading="saveTplLoading" @click="submitSaveTemplate">确认保存</el-button>
      </template>
    </el-dialog>

    <!-- 字段与流程引用总览弹窗 -->
    <el-dialog v-model="fieldRefVisible" :fullscreen="fieldRefFullscreen" width="880px" append-to-body>
      <template #header>
        <div class="flex items-center justify-between pr-6">
          <div class="flex items-center gap-1.5">
            <span class="text-base font-semibold text-slate-800">表单字段与流程引用总览</span>
            <FieldHelpTip content="展示当前表单所有字段的Key及其在条件分支、审批矩阵、处理器和全局联动中的引用关系；修改被引用字段的Key前请同步更新对应流程配置。" />
          </div>
          <WindowZoomToggle v-model="fieldRefFullscreen" />
        </div>
      </template>
      <el-table :data="fieldRefRows" border stripe max-height="460">
        <el-table-column prop="group" label="所属区域" width="140" />
        <el-table-column prop="label" label="字段名称" min-width="150" />
        <el-table-column prop="key" label="字段标识 (Key)" min-width="160">
          <template #default="{ row }">
            <code class="rounded bg-slate-100 px-1.5 py-0.5 text-xs text-indigo-700">{{ row.key }}</code>
          </template>
        </el-table-column>
        <el-table-column prop="type" label="组件类型" width="110" />
        <el-table-column label="流程引用情况" min-width="220">
          <template #default="{ row }">
            <template v-if="row.refs.length">
              <el-tag v-for="r in row.refs" :key="r" size="small" type="warning" class="mr-1 mb-1">{{ r }}</el-tag>
            </template>
            <span v-else class="text-xs text-slate-400">暂未被流程节点引用</span>
          </template>
        </el-table-column>
      </el-table>
    </el-dialog>
  </div>
</template>

<style lang="scss" scoped>
  .form-design-wrap {
    padding: 12px;
    :deep(.Everright-formEditor-Main) {
      background-color: var(--el-bg-color);
      overflow: auto;
    }
  }
</style>
