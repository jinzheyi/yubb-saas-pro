<template>
  <div class="pageWrap bgc">
    <div :class="['h-full mr-2 aside-wrap', isCollapsed ? 'aside-wrap--collapsed' : '']">
      <div :class="['trigger-bar', isCollapsed ? 'trigger-bar--collapsed' : '']" @click="isCollapsed = !isCollapsed">
        <div class="bar__top"></div>
        <div class="bar__bottom"></div>
      </div>
      <el-card class="h-full border-none menu-card" shadow="never">
        <template #header>
          <div class="flex justify-between">
            <div class="card-header">
              <span>{{ $t('bpm.k1123') }}</span>
            </div>
            <div class="">
              <el-space>
                <el-icon :style="{ color: 'var(--el-color-primary)' }" class="cursor-pointer" size="22" @click="addHandler('tree')"><Plus /> </el-icon>
                <el-icon class="cursor-pointer" size="22" @click="getGroup"><Refresh /></el-icon>
              </el-space>
            </div>
          </div>
        </template>

        <el-input v-model="groupFilterText" :placeholder="$t('bpm.k1339')" clearable />
        <el-tree
          ref="treeRef"
          v-loading="showGroupLoading"
          class="menu-tree-box py-3"
          :data="treeData"
          node-key="id"
          :current-node-key="''"
          :highlight-current="true"
          :expand-on-click-node="false"
          :props="{ label: 'name', children: 'children' }"
          default-expand-all
          :filter-node-method="filterNode"
          @node-click="leftTreeClick"
        >
          <template #default="{ node, data }">
            <span class="custom-tree-node">
              <span class="label">{{ node.label }}</span>
              <span v-if="node.label !== treeParentName" class="do">
                <el-icon :style="{ color: 'var(--el-color-primary)' }" size="24" @click.stop="addHandler('table', data)"><Plus /></el-icon>
                <el-icon :style="{ color: 'var(--el-color-primary)' }" size="24" @click.stop="dicEdit(data)"><Edit /></el-icon>
                <el-icon :style="{ color: 'var(--el-color-error)' }" size="24" @click.stop="dictDel(node, data)"><Delete /></el-icon>
              </span>
            </span>
          </template>
        </el-tree>
      </el-card>
    </div>
    <div class="content-warp flex-column-page-wrap">
      <!-- 公用搜索组件 -->
      <LeSearchForm ref="searchForm" v-model:searchData="searchData" :forms="forms" :loading="tableOpts.options.loading"/>
      <!--  LeTable 组件使用  -->
      <LeTable
        ref="tableRef"
        v-model:searchParams="tableOpts.searchParams"
        v-bind="tableOpts"
        v-model:curRow="tableOpts.curRow"
        v-model:checked-options="checkedColumns"
        :columns="activeColumns"
      >
        <template #toolLeft>
          <el-button plain :icon="Plus" type="primary" @click="addHandler('tableTemplate')">{{ $t('ui.add') }}</el-button>
          <el-button plain :icon="Delete" :disabled="curSelectionRows.length === 0" type="danger" @click="batch_del">{{ $t('ui.delete') }}</el-button>
        </template>

        <template #filterAvatarSlot="scope">
          <el-avatar :src="scope.row.avatar" size="small"/>
        </template>

        <template #statusSlot="scope">
          <template v-if="scope?.row?.id !== undefined">
            <el-tag v-if="scope.row.status === 3">{{ $t('bpm.k0529') }}</el-tag>
            <el-switch v-else v-model="scope.row.status" :disabled="Boolean(scope.row.isPreset)" :active-value="1" :inactive-value="0" @change="handleStatusChange(scope.row)"/>
          </template>
        </template>

        <template #refSlot="scope">
          <el-tag
            v-if="scope?.row"
            :type="(scope.row.activeRefCount ?? scope.row.refCount) > 0 ? 'warning' : 'info'"
            :effect="scope.row.refCount > 0 ? 'light' : 'plain'"
            class="cursor-pointer"
            @click="openUsage(scope.row)"
          >
            <template v-if="(scope.row.activeRefCount ?? 0) > 0 && (scope.row.historyRefCount ?? 0) > 0">
              当前 {{ scope.row.activeRefCount }} / 历史 {{ scope.row.historyRefCount }}
            </template>
            <template v-else-if="(scope.row.activeRefCount ?? 0) > 0">
              被引用 {{ scope.row.activeRefCount }} 处
            </template>
            <template v-else-if="(scope.row.historyRefCount ?? 0) > 0">
              仅历史引用 {{ scope.row.historyRefCount }} 处
            </template>
            <template v-else>
              {{ scope.row.refCount > 0 ? `被引用 ${scope.row.refCount} 处` : $t('bpm.k0829') }}
            </template>
          </el-tag>
        </template>

        <template #actionSlot="scope">
          <div v-if="scope?.row" class="flex items-center justify-end gap-2">
            <template v-if="scope.row.type === 0">
              <el-tooltip effect="dark" :content="$t('bpm.k1452')" placement="top">
                <el-icon class="shrink-0 text-lg text-icon-color cursor-pointer" @click="previewTemplateEv(scope.row)"><View /></el-icon>
              </el-tooltip>
              <el-tooltip effect="dark" :content="$t('bpm.k1166')" placement="top">
                <LeIcon class="shrink-0 text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-material-design" @click="designTemplateEv(scope.row)" />
              </el-tooltip>
              <el-tooltip effect="dark" :content="$t('bpm.k0390')" placement="top">
                <el-icon class="shrink-0 text-lg text-icon-color cursor-pointer" @click="cloneTemplateEv(scope.row)"><CopyDocument /></el-icon>
              </el-tooltip>
            </template>

            <el-tag v-if="scope.row.isPreset" size="small" type="warning" effect="plain">官方示例</el-tag>

            <LeIcon
              v-if="!scope.row.isPreset"
              class="shrink-0 text-lg text-icon-color cursor-pointer icon-mage--edit"
              icon-class="icon-processInfo-mage--edit"
              @click="tableTemplateEdit(scope.row)"
            />

            <LeIcon
              v-if="!scope.row.isPreset && scope.row.status !== 3"
              class="shrink-0 text-lg text-rose-700 cursor-pointer"
              icon-class="icon-processInfo-iconoir--trash"
              @click="table_del1(scope.row)"
            />
          </div>
        </template>
      </LeTable>
    </div>

    <LeFormConfigDialog
      v-if="visible"
      ref="dialogDictRef"
      v-model="visible"
      :title="`${isCreate ? $t('bpm.k0756') : $t('bpm.k1067')}表单分类`"
      width="600px"
      :form-data="activeData"
      :form-options="formOptions"
      @submit="submitHandler"
    />

    <LeFormConfigDialog
      v-if="visibleTemplate"
      ref="dialogTemplateRef"
      v-model="visibleTemplate"
      :title="`${isCreate ? $t('bpm.k0756') : $t('bpm.k1067')}表单模板`"
      width="600px"
      :form-data="activeDataTemplate"
      :form-options="formTemplateOptions"
      @submit="submitTemplateHandler"
    />

    <!-- 表单设计Dialog -->
    <design-form ref="designForm" v-model="visibleDesignForm" :record="recordObject" @success-fn="queryList"/>

    <!-- 表单预览Dialog -->
    <form-detail v-if="visiblePreview" v-model="visiblePreview" :template-id="String(previewTemplateId)" />

    <!-- 表单模板引用位置 -->
    <el-dialog v-model="usageVisible" :title="`引用位置 - ${usageTemplateName}`" width="760px" append-to-body>
      <div v-loading="usageLoading">
        <el-empty v-if="!usageLoading && usageList.length === 0" :description="$t('bpm.k1181')" />
        <template v-else>
          <el-alert
            v-if="!usageLoading && usageList.length > 0"
            :type="usageSummary.activeCount === 0 ? 'info' : 'warning'"
            :closable="false"
            show-icon
            class="mb-3"
          >
            <template #title>
              当前版本引用 {{ usageSummary.activeCount }} 处 · 历史版本引用 {{ usageSummary.historyCount }} 处
              <span v-if="usageSummary.activeCount === 0" class="ml-1 text-xs opacity-80">
                （当前仅被历史归档版本引用，用于保证历史审批单据回显）
              </span>
            </template>
          </el-alert>
          <el-table :data="usageList" size="small" border>
            <el-table-column prop="processName" :label="$t('ui.processName')" min-width="180" />
            <el-table-column prop="processVersion" :label="$t('bpm.k0960')" width="155">
              <template #default="{ row }">
                <div class="flex items-center gap-1.5">
                  <span>V{{ row.processVersion ?? '-' }}</span>
                  <el-tag v-if="row.isHistory || row.processState === 2" size="small" type="info" effect="plain">
                    历史版本
                  </el-tag>
                  <el-tag v-else-if="row.processState === 1" size="small" type="success" effect="plain">
                    当前启用
                  </el-tag>
                  <el-tag v-else size="small" type="warning" effect="plain">
                    当前停用
                  </el-tag>
                </div>
              </template>
            </el-table-column>
            <el-table-column prop="location" :label="$t('bpm.k0567')" min-width="200" />
          </el-table>
        </template>
      </div>
    </el-dialog>
  </div>
</template>
<script lang="tsx" setup>
  defineOptions({ name: 'BpmForm' })
  import formCategory from '@/api/bpm/formcategory';
  import formtemplate from '@/api/bpm/formtemplate';
  import { computed, nextTick, onDeactivated, ref, watch } from 'vue';

  // 页面切走/隐藏时关闭全部弹层，防止 keep-alive 缓存下 teleport 残留遮挡新页面
  onDeactivated(() => {
    usageVisible.value = false
  })

  import { ElMessage, ElTree, ElMessageBox } from 'element-plus';
  import { Plus, Delete, Refresh, Edit, View, CopyDocument } from '@element-plus/icons-vue';
  import { useTablePage } from '@/hooks/useTablePage';

  import DesignForm from './designForm.vue';
  import FormDetail from '@/components/flowComponents/scWorkflow/nodes/formDetail.vue';
  import { statusOptions, templateForms, typeOptions, typeOptions_config } from './data.tsx';
import { bt } from '@/utils/bpmI18n'

  const treeParentName = '所有';
  const isCollapsed = ref(false);
  const visible = ref(false); // 弹窗显示隐藏
  const visibleTemplate = ref(false); // 弹窗显示隐藏
  const visibleDesignForm = ref(false); // 弹窗显示隐藏
  const visiblePreview = ref(false);
  const previewTemplateId = ref('');
  const usageVisible = ref(false);
  const usageLoading = ref(false);
  const usageList = ref<any[]>([]);
  const usageSummary = ref({ activeCount: 0, historyCount: 0 });
  const usageTemplateName = ref('');
  const openUsage = async (row: any) => {
    usageTemplateName.value = row?.name || '';
    usageList.value = [];
    usageSummary.value = { activeCount: 0, historyCount: 0 };
    usageVisible.value = true;
    usageLoading.value = true;
    try {
      const res = await formtemplate.formTemplateUsageApi(row.id);
      const refs = Array.isArray(res?.references) ? res.references : [];
      usageList.value = refs;
      const activeCount = typeof res?.activeCount === 'number'
        ? res.activeCount
        : refs.filter((r: any) => !(r.isHistory || r.processState === 2)).length;
      const historyCount = typeof res?.historyCount === 'number'
        ? res.historyCount
        : refs.length - activeCount;
      usageSummary.value = { activeCount, historyCount };
    } catch {
      usageList.value = [];
      usageSummary.value = { activeCount: 0, historyCount: 0 };
    } finally {
      usageLoading.value = false;
    }
  };
  const previewTemplateEv = (row: any) => {
    previewTemplateId.value = row.id;
    visiblePreview.value = true;
  };
  const cloneTemplateEv = async (row: any) => {
    await formtemplate.formTemplateAddOrEditSaveApi({
      formCategoryId: row.formCategoryId ?? row.categoryId ?? searchData.value.formCategoryId,
      name: `${row.name}_副本`,
      type: row.type,
      remark: row.remark,
      content: row.content,
      sort: row.sort ?? 0,
      status: 1,
    });
    ElMessage.success(bt('bpm.k0520'));
    queryList();
  };
  const isCreate = ref(true);
  const activeData = ref({});
  const recordObject = ref({});
  const activeDataTemplate = ref({});
  // 当前模式
  type CurMode = 'tree' | 'table';
  const current_mode = ref<CurMode>('table');
  const findFormItemByProp = (_forms: any[], prop: string) => {
    return _forms.find((v) => v.prop === prop) || {};
  };
  const formsDialog = [
    {
      prop: 'pid',
      label: bt('bpm.k0631'),
      itemType: 'cascader',
      props: {
        value: 'id',
        label: 'name',
        emitPath: false,
        checkStrictly: true,
      },
      filterable: true,
      clearable: true,
      placeholder: bt('bpm.k0068'),
      options: [],
      rules: [],
      visible: true,
    },
    {
      prop: 'name',
      label: bt('bpm.k0211'),
      itemType: 'input',
      rules: [{ required: true, message: bt('bpm.k1231'), trigger: 'blur' }],
    },
    {
      prop: 'status',
      label: bt('bpm.k0963'),
      itemType: 'switch',
      activeText: '正常',
      inactiveText: '禁用',
    },
    {
      prop: 'sort',
      label: bt('bpm.k0682'),
      itemType: 'inputNumber',
      rules: [{ required: true, message: bt('bpm.k1239'), trigger: 'blur' }],
    },
    {
      prop: 'remark',
      label: bt('bpm.k0383'),
      itemType: 'input',
    },
  ];
  // 新增的表单 和 编辑的表单
  const formOptions = ref({
    forms: formsDialog,
    labelWidth: 120,
    span: 30,
    showResetBtn: true,
    formConfig: {
      showCancelBtn: true,
      submitLoading: false,
    },
  });

  watch(current_mode, (mode: CurMode) => {
    const curFormItem = findFormItemByProp(formOptions.value.forms, 'pid');
    curFormItem.visible = true;
  });
  const showGroupLoading = ref(false);
  const groupFilterText = ref('');
  const treeRef = ref<InstanceType<typeof ElTree>>();

  // 新增的表单模板 和 编辑的表单模板
  const formTemplateOptions = computed(() => {
    return {
      forms: templateForms,
      labelWidth: 120,
      span: 30,
      showResetBtn: true,
      formConfig: {
        showCancelBtn: true,
        submitLoading: false,
      },
    };
  });

  const filterNode = (value: string, data: any) => {
    if (!value) return true;
    return data.name.includes(value);
  };

  const treeData = ref([]);

  // 将树形结构扁平化
  const treeForArr = (data) => {
    const flattened = [];
    for (const item of data) {
      flattened.push(item);
      if (item.children && item.children.length > 0) {
        flattened.push(...treeForArr(item.children));
      }
    }
    return flattened;
  };

  // 获取左侧菜单数据
  const getGroup = async () => {
    showGroupLoading.value = true;
    try {
      const data = (await formCategory.formCategoryListTreeApi({})) || [];
      findFormItemByProp(formOptions.value.forms, 'pid').options = data;
      findFormItemByProp(formTemplateOptions.value.forms, 'formCategoryId').options = data;
      treeData.value = [{ id: '', name: treeParentName, children: data }];
    } catch (e) {
      console.error(e);
      treeData.value = [{ id: '', name: treeParentName, children: [] }];
    } finally {
      showGroupLoading.value = false;
    }
  };

  const selectedTreeNode = ref<any>(null);

  // 左侧菜单点击
  const leftTreeClick = (data) => {
    selectedTreeNode.value = data?.id ? data : null;
    searchData.value = { ...searchData.value, formCategoryId: data.id ? data.id : null };
  };

  // 表格搜索条件
  const forms = ref([
    {
      prop: 'name',
      label: bt('bpm.k0865'),
      itemType: 'input',
      placeholder: bt('bpm.k1241'),
    },
    {
      prop: 'type',
      label: bt('bpm.k1034'),
      itemType: 'select',
      placeholder: bt('bpm.k1281'),
      options: typeOptions,
    },
    {
      prop: 'status',
      label: bt('bpm.k0965'),
      itemType: 'select',
      placeholder: bt('bpm.k1280'),
      options: statusOptions,
    },
  ]);
  // table列表数据请求
  const queryList = async () => {
    const { options, searchParams } = tableOpts;
    options.loading = true;
    try {
      const { records: list, total } = await formtemplate.formTemplatePageApi(searchParams);
      tableOpts.total = total;
      tableOpts.list = list;
    } catch {
      tableOpts.total = 0;
      tableOpts.list = [];
    } finally {
      options.loading = false;
    }
  };

  // table 参数
  const columns = [
    {
      prop: 'name',
      label: bt('bpm.k0864'),
      minWidth: 130,
    },
    {
      prop: 'code',
      label: bt('bpm.k1066'),
      minWidth: 160,
    },
    {
      prop: 'type',
      label: bt('bpm.k1033'),
      minWidth: 90,
      formatter: (row, column, cellValue) => {
        return typeOptions_config[cellValue] || '-';
      },
    },
    {
      prop: 'status',
      label: bt('bpm.k0963'),
      minWidth: 90,
      slots: {
        default: 'statusSlot',
      },
    },
    {
      prop: 'remark',
      label: bt('bpm.k0383'),
      minWidth: 90,
    },
    {
      prop: 'refCount',
      label: bt('bpm.k0568'),
      minWidth: 120,
      slots: {
        default: 'refSlot',
      },
    },
    {
      prop: 'sort',
      label: bt('bpm.k0682'),
      minWidth: 70,
    },
    {
      prop: 'action',
      label: bt('bpm.k0723'),
      width: 170,
      minWidth: 170,
      fixed: 'right',
      align: 'right',
      slots: {
        default: 'actionSlot',
      },
    },
  ];

  const { searchData, tableOpts, checkedColumns, activeColumns, curSelectionRows, updateParams } = useTablePage(
    {
      options: {
        showIndex: false,
      },
      // 需要展示的列
      columns,
      // 控制列配置
      columnsConfig: {
        columns,
      },
    },
    {
      queryList,
      fetchImmediate: false,
    }
  );

  // 删除
  const deleteItem = async (ids) => {
    await formCategory.formCategoryDeleteApi(ids);
    if (current_mode.value === 'tree') {
      getGroup();
    }
    updateParams();
    ElMessage.success(`删除成功~`);
  };

  // 单个删除
  const table_del = (row) => {
    deleteItem([row.id]);
  };

  //批量删除
  const batch_del = () => {
    const ids = curSelectionRows.value.map((item) => item.id); // 多选数据
    ElMessageBox.confirm(bt('bpm.k0779'), bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'error',
      buttonSize: 'default',
    }).then(() => {
      deleteTemplateItem(ids);
    });
  };

  const table_edit = async (row) => {
    isCreate.value = false;
    activeData.value = { ...row, status: !!row.status };
    visible.value = true;
  };

  const tableTemplateEdit = async (row) => {
    isCreate.value = false;
    activeDataTemplate.value = { ...row, status: !!row.status };
    visibleTemplate.value = true;
  };

  const designTemplateEv = async (row) => {
    recordObject.value = { ...row };
    visibleDesignForm.value = true;
  };

  const table_del1 = (row: any) => {
    ElMessageBox.confirm(`确认删除「${row.name}」这条数据？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'error',
    }).then(async () => {
      deleteTemplateItem([row.id]);
    });
  };

  const deleteTemplateItem = async (ids) => {
    await formtemplate.formTemplateDeleteApi(ids);
    ElMessage.success(`删除成功~`);
    updateParams();
  };
  // 弹窗事件
  const submitHandler = async (params) => {
    try {
      formOptions.value.formConfig.submitLoading = true;
      params.status = params.status ? 1 : 0;
      if (activeData.value.id) {
        params.id = activeData.value.id;
        params.pid = params.pid || 0;
      } else {
        params.pid = params.pid || 0;
      }
      await formCategory.formCategoryAddOrEditSaveApi(params);
      ElMessage.success(`${isCreate.value ? '新增' : '修改'}成功~`);
      visible.value = false;
      getGroup();
      // updateParams()
    } finally {
      formOptions.value.formConfig.submitLoading = false;
    }
  };

  // 模板弹窗
  const submitTemplateHandler = async (params) => {
    try {
      formTemplateOptions.value.formConfig.submitLoading = true;
      params.status = params.status ? 1 : 0;
      params.id = activeDataTemplate.value.id ? activeDataTemplate.value.id : null;
      await formtemplate.formTemplateAddOrEditSaveApi(params);
      ElMessage.success(`${isCreate.value ? '新增' : '修改'}成功~`);
      visibleTemplate.value = false;
      updateParams();
    } finally {
      formTemplateOptions.value.formConfig.submitLoading = false;
    }
  };

  const generateFormCode = () => {
    const now = new Date();
    const pad = (n: number) => String(n).padStart(2, '0');
    return `FORM_${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}${pad(now.getHours())}${pad(now.getMinutes())}${pad(now.getSeconds())}`;
  };

  const addHandler = (mode, nodeData?: any) => {
    isCreate.value = true;
    if (mode !== 'tableTemplate') {
      const node = nodeData || selectedTreeNode.value;
      // 点击树节点 + 号时默认定位到该节点作为父分类；否则按当前选中节点决定父分类
      const defaultPid = nodeData?.id
        ? nodeData.id
        : node?.id
          ? (node.pid && String(node.pid) !== '0' ? node.pid : node.id)
          : '';
      activeData.value = {
        pid: defaultPid,
        status: true,
        sort: 0,
      };
      visible.value = true;
      current_mode.value = mode;
    } else {
      activeDataTemplate.value = {
        formCategoryId: searchData.value.formCategoryId || '',
        code: generateFormCode(),
        // 设计表单
        type: 0,
        status: true,
        sort: 0,
      };
      visibleTemplate.value = true;
    }
  };

  // 删除左侧树
  const dictDel = (node, data) => {
    current_mode.value = 'tree';
    ElMessageBox.confirm(`确定删除 ${data.name} 项吗？`, bt('bpm.k0700'))
      .then(async () => {
        // try {
        deleteItem([data.id]);
        // } catch (e) {
        // 	ElMessage.error(`删除失败~`)
        // }
      })
      .catch(() => {});
  };

  const dicEdit = (data) => {
    current_mode.value = data.pid !== '0' ? 'table' : 'tree';
    table_edit(data);
  };

  const handleStatusChange = (row: any) => {
    if (!row || row.id === undefined || row.id === null) return;
    // 状态 0、禁用 1、正常
    const status = row.status;
    const text = Number(row.status) === 0 ? '禁用' : '启用';
    ElMessageBox.confirm(bt('bpm.k1221') + text + '当前数据?', bt('bpm.k0700'), { type: 'warning' })
      .then(async () => {
        await formtemplate.formTemplateStatusApi(row.id, status);
        ElMessage.success(`${text}成功`);
      })
      .catch(() => {
        row.status = Number(row.status) === 0 ? 1 : 0;
      });
  };

  nextTick(() => {
    getGroup();
    queryList();
  });

  watch(groupFilterText, (val) => {
    treeRef.value!.filter(val);
  });

  watch(
    treeData,
    (val) => {
      const options = Array.isArray(val) && val[0]?.children ? val[0].children : val;
      findFormItemByProp(formOptions.value.forms, 'pid').options = options;
      findFormItemByProp(formTemplateOptions.value.forms, 'formCategoryId').options = options;
    },
    { immediate: true }
  );
</script>
<style scoped lang="scss">
  @media (max-width: 750px) {
    .pageWrap {
      flex-direction: column;
      overflow-y: auto;
      :deep(.aside-wrap) {
        margin-bottom: 10px;
        margin-right: 0;
        //height: 50%;
        .menu-card {
          .el-card__body {
            width: 100%;
          }
        }
        .trigger-bar {
          display: none;
        }
      }
      /*.menu-card {

		}*/
      .content-warp {
        width: 100%;
      }
    }
  }
  .custom-tree-node {
    display: flex;
    flex: 1;
    align-items: center;
    justify-content: space-between;
    font-size: 14px;
    padding-right: 24px;
    height: 100%;
  }

  .custom-tree-node .code {
    font-size: 12px;
    color: #999;
  }

  .custom-tree-node {
    .do {
      display: none;
    }
  }

  .custom-tree-node .do i {
    margin-left: 3px;
    color: #999;
    padding: 3px;
    font-size: 20px;
  }

  .custom-tree-node .do i:hover {
    color: #333;
  }

  .custom-tree-node {
    &:hover {
      .code {
        display: none;
      }
    }
  }

  .custom-tree-node:hover .do {
    display: inline-flex;
    align-items: center;
  }

  .content-warp {
    // 300 + 28
    width: calc(100% - 328px);
  }
  .aside-wrap--collapsed {
    margin-left: -10px;
    .menu-card {
      width: 0;
    }
  }
</style>
