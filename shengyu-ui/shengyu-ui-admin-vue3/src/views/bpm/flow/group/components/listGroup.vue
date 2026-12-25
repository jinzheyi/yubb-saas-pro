<template>
  <div class="list_group_container">
    <div v-if="!hideAddInput" class="group_list">
      <div class="group_header flex flex-pack-justify items-center">
        <div class="group_header_title">
          <span>
            <el-input v-model="listGroupName" v-autoFocus :placeholder="$t('bpm.k1246')" @blur="addFlowGroup" />
          </span>
        </div>
      </div>
    </div>
    <draggable v-bind="dragOptions" v-model="categoryList" handle=".group_header" item-key="categoryId" @update:model-value="update_item_categoryList">
      <template #item="{ element: item, index }">
        <CategoryItem
          :item="item"
          :level="0"
          :is-last="index === categoryList.length - 1"
          :parent-name="''"
          :drag-options="dragOptions"
          :flow-icon-prefix="flowIconPrefix"
          :filter-type="filterType"
          :filter-state="filterState"
          @add-classify="onAddClassify"
          @edit-start="(data) => editFlowGroup('edit', data, findCategoryIndex(data.categoryId))"
          @edit-save="(data) => editFlowGroup('save', data, findCategoryIndex(data.categoryId))"
          @delete="deleteFlowGroup"
          @admin="openAdminDialog"
          @process-sort-change="update_categoryListSort"
          @history="historyEv"
          @update="updateEv"
          @copy="copyEv"
          @enabled="enabledEv"
          @stop="stopEv"
        />
      </template>
    </draggable>

    <!-- 分组管理员设置弹窗 -->
    <el-dialog v-model="adminDialogVisible" :title="$t('bpm.k0215')" width="520px" append-to-body>
      <div class="mb-3 text-xs leading-5 text-slate-500">
        {{ $t('bpm.k1161') }}
      </div>
      <el-form label-width="90px">
        <el-form-item :label="$t('bpm.k0883')">
          <span>{{ adminItem?.categoryName }}</span>
        </el-form-item>
        <el-form-item :label="$t('ui.admin')">
          <SelectUser v-model="adminUsers" class="w-full" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="adminDialogVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" :loading="adminSaving" @click="saveAdminIds">{{ $t('ui.save') }}</el-button>
      </template>
    </el-dialog>

    <div v-if="hasNoFilteredResults" class="empty-filter-box">
      <el-empty :description="$t('bpm.k0801')" :image-size="88">
        <el-button type="primary" plain size="small" @click="$emit('reset-filter')">{{ $t('bpm.k1436') }}</el-button>
      </el-empty>
    </div>

    <el-dialog v-model="classifyVisible" :title="$t('bpm.k0938')" width="460px">
      <div style="width: 90%;display: block;margin: 16px auto;">
        <div style="margin-bottom: 8px;">父级流程组：{{ classifyItem.categoryName }}</div>
        <el-input v-model="classifyGroupName" v-autoFocus :placeholder="$t('bpm.k1246')" />
      </div>
      <template #footer>
        <el-button @click="classifyVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" @click="handleOk">{{ $t('ui.confirm') }}</el-button>
      </template>
    </el-dialog>

    <!-- 历史流程版本 -->
    <history-process-list
      v-if="visibleHistory"
      ref="historyDialog"
      v-model="visibleHistory"
      :item="currentProcess"
      @success-fn="flowGroupListAll"
    />
  </div>
</template>

<script lang="tsx" setup>
  import Draggable from 'vuedraggable';
  import { ref, computed, watch, onActivated, nextTick, onMounted, h } from 'vue';
  import { Plus as PlusSquareOutlined } from '@element-plus/icons-vue';
  import flowGroup from '@/api/bpm/group';
  import flowDefinition from '@/api/bpm/definition';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import process from '@/api/bpm/process';
  import router from '@/router';
  import { debounce, flowIconPrefix /*, getAssetsFile*/ } from '@/utils/index';
  import HistoryProcessList from './historyProcessList.vue';
  import SelectUser from '@/components/flowComponents/SelectUser.vue';
  import CategoryItem from './CategoryItem.vue';
  import { useTagsViewStore } from '@/store/modules/tagsView';
import { bt } from '@/utils/bpmI18n'
  const tagsView = useTagsViewStore();

  const props = withDefaults(defineProps<{
    filterType?: string;
    filterState?: string;
  }>(), {
    filterType: 'all',
    filterState: 'all',
  });

  const emit = defineEmits(['counts-change', 'reset-filter']);

  const categoryList = ref<any[]>([]);
  const hideAddInput = ref(true);
  const visibleHistory = ref(false);
  const currentProcess = ref({});
  const listGroupName = ref('');
  const classifyVisible = ref(false)
  const classifyGroupName = ref('')
  const classifyItem = ref({})
  const dragOptions = {
    animation: 200,
    group: 'processId',
    disabled: false,
    ghostClass: 'ghost',
  };
  const drag = ref(false);
  // 显示隐藏添加流程组元素
  const showAddInput = () => {
    hideAddInput.value = !hideAddInput.value;
  };

  // 新增流程组
  const addFlowGroup = async () => {
    if (!listGroupName.value.trim()) {
      listGroupName.value = '';
      showAddInput();
      return false;
    }
    try {
      const param = {
        name: listGroupName.value.trim(),
        sort: 0,
      };
      await flowGroup.flowGroupAddOrEditSaveApi(param);
      listGroupName.value = '';
      showAddInput();
      flowGroupListAll();
    } catch (e) {
    }
  };

  // 递归收集所有分类的排序信息
  const collectCategorySortInfo = (categories: any[]): any[] => {
    const result: any[] = [];
    for (const category of categories) {
      result.push({
        categoryId: category.categoryId,
        processIds: category.processList && category.processList.length ? category.processList.map((_v: any) => _v.processId) : undefined,
      });
      if (category.children && category.children.length > 0) {
        result.push(...collectCategorySortInfo(category.children));
      }
    }
    return result;
  };

  const update_categoryListSort = debounce(() => {
    flowDefinition.updateProcessSortApi(collectCategorySortInfo(categoryList.value));
  }, 50);

  const update_item_categoryList = (_values: any[]) => {
    update_categoryListSort();
  };

  // 递归查找分类索引路径
  const findCategoryIndex = (categoryId: string, categories: any[] = categoryList.value, path: number[] = []): number => {
    for (let i = 0; i < categories.length; i++) {
      if (categories[i].categoryId === categoryId) {
        return i;
      }
      if (categories[i].children && categories[i].children.length > 0) {
        const found = findCategoryIndex(categoryId, categories[i].children, [...path, i]);
        if (found !== -1) return found;
      }
    }
    return -1;
  };

  // 递归查找并更新分类
  const findAndUpdateCategory = (categoryId: string, updateFn: (item: any) => void, categories: any[] = categoryList.value): boolean => {
    for (const category of categories) {
      if (category.categoryId === categoryId) {
        updateFn(category);
        return true;
      }
      if (category.children && category.children.length > 0) {
        if (findAndUpdateCategory(categoryId, updateFn, category.children)) {
          return true;
        }
      }
    }
    return false;
  };

  // 流程组列表
  const flowGroupListAll = async (item = {}) => {
    try {
      const data: any = await flowDefinition.flowDefinitionListCategoryApi(item);
      categoryList.value = data || [];
    } catch (e) {
    }
  };

  const collectCounts = (categories: any[]) => {
    const counts = { all: 0, main: 0, business: 0, child: 0 };
    const walk = (nodes: any[]) => {
      for (const node of nodes || []) {
        for (const p of node.processList || []) {
          counts.all += 1;
          if (p.processType === 'child') counts.child += 1;
          else if (p.processType === 'business') counts.business += 1;
          else counts.main += 1;
        }
        if (node.children?.length) walk(node.children);
      }
    };
    walk(categories);
    return counts;
  };

  watch(categoryList, (list) => {
    emit('counts-change', collectCounts(list));
  }, { deep: true, immediate: true });

  const hasMatchingInTree = (nodes: any[]): boolean => {
    const isFiltered = props.filterType !== 'all' || props.filterState !== 'all';
    if (!isFiltered) return nodes.length > 0;
    const matches = (p: any) => {
      if (props.filterType !== 'all') {
        const t = p.processType === 'child' ? 'child' : p.processType === 'business' ? 'business' : 'main';
        if (t !== props.filterType) return false;
      }
      if (props.filterState !== 'all') {
        const target = props.filterState === 'enabled' ? 1 : 0;
        const actual = p.processState === 0 ? 0 : 1;
        if (actual !== target) return false;
      }
      return true;
    };
    for (const node of nodes || []) {
      if ((node.processList || []).some(matches)) return true;
      if (node.children?.length && hasMatchingInTree(node.children)) return true;
    }
    return false;
  };

  const hasNoFilteredResults = computed(() => {
    if (!categoryList.value.length) return false;
    return !hasMatchingInTree(categoryList.value);
  });

  //添加分类
  const onAddClassify = (item: any) => {
    classifyItem.value = {...item}
    classifyVisible.value = true
  }

  const handleOk = async () => {
    try {
      const param = {
        parentId: classifyItem.value.categoryId,
        name: classifyGroupName.value,
        sort: 0,
      };
      await flowGroup.flowGroupAddOrEditSaveApi(param);
      flowGroupListAll()
    } catch (e) {
    } finally {
      classifyVisible.value = false
      classifyGroupName.value = ''
      classifyItem.value = {}
    }
  }

  // 流程组删除
  const deleteFlowGroup = (item: any) => {
    try {
      ElMessageBox.confirm(bt('bpm.k0778'), bt('bpm.k0700'), {
        confirmButtonText: bt('bpm.k1005'),
        cancelButtonText: bt('bpm.k0293'),
        type: 'error',
        buttonSize: 'default',
      })
        .then(async () => {
          await flowGroup.flowGroupDeleteApi([item.categoryId]);
          flowGroupListAll();
          ElMessage({
            message: bt('bpm.k0227'),
            type: 'success',
          });
        })
        .catch(() => {
        });
    } catch (e) {
    }
  };

  /**
   * 编辑流程组函数
   *
   * @param type 操作类型，'edit'表示编辑，其他表示保存
   * @param item 当前项
   * @param idx 当前项的索引
   * @returns 如果type为'edit'，则返回false；否则返回undefined
   */
  // 分组管理员设置
  const adminDialogVisible = ref(false);
  const adminSaving = ref(false);
  const adminItem = ref<any>(null);
  const adminUsers = ref<{ id: string; name: string }[]>([]);

  const openAdminDialog = (item: any) => {
    adminItem.value = item;
    const ids = String(item.adminIds || '').split(',').map((v: string) => v.trim()).filter(Boolean);
    const names = String(item.adminNames || '').split('、');
    adminUsers.value = ids.map((id, i) => ({ id, name: names[i] || id }));
    adminDialogVisible.value = true;
  };

  const saveAdminIds = async () => {
    if (!adminItem.value) return;
    adminSaving.value = true;
    try {
      const param = {
        id: adminItem.value.categoryId,
        name: adminItem.value.categoryName,
        adminIds: adminUsers.value.map((u) => u.id).join(','),
      };
      await flowGroup.flowGroupAddOrEditSaveApi(param);
      ElMessage.success(bt('bpm.k0216'));
      adminDialogVisible.value = false;
      flowGroupListAll();
    } catch (e) {
    } finally {
      adminSaving.value = false;
    }
  };

  const editFlowGroup = async (type: string, item: any, idx: number) => {
    if (type === 'edit') {
      findAndUpdateCategory(item.categoryId, (category) => {
        category.editor = true;
      });
      return false;
    }
    try {
      findAndUpdateCategory(item.categoryId, (category) => {
        category.editor = false;
      });
      const param = {
        id: item.categoryId,
        name: item.categoryName,
      };
      await flowGroup.flowGroupAddOrEditSaveApi(param);
      flowGroupListAll();
    } catch (e) {
    }
  };

  // 删除
  const stopEv = (ele: any) => {
    ElMessageBox.confirm(`确认删除「${ele.processName}」流程？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'error',
    }).then(async () => {
      await process.progressDeleteApi({ id: ele.processId });
      flowGroupListAll();
    });
  };

  /**
   * 启用/禁用事件处理函数
   *
   * @param id 要启用/禁用的元素的ID
   * @param state 启用/禁用的状态，1表示启用，0表示禁用
   * @returns 无返回值，执行异步操作
   */
  const enabledEv = async (ele: any, state: number) => {
    ElMessageBox.confirm(`您即将${state === 1 ? '启用' : '禁用'}「${ele.processName}」流程，是否确认？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'warning',
    }).then(async () => {
      await process.processUpdateStateApi({ id: ele.processId, state: state });
      ElMessage.success(bt('bpm.k0726'));
      flowGroupListAll();
    });
  };

  /**
   * 复制事件处理函数
   *
   * @returns 无返回值，执行异步操作
   */
  const copyEv = (ele: any) => {
    ElMessageBox.confirm(`您即将复制「${ele.processName}」流程，是否确认？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'info',
    }).then(async () => {
      await process.progressCloneApi({ id: ele.processId });
      flowGroupListAll();
    });
  };

  // 修改
  const updateEv = async (element: any) => {
    const jumpRouterUrl = `/bpm/create?type=${element.processType === 'main' ? 'index' : element.processType}&id=${element.processId}`;
    router.push(jumpRouterUrl);
  };

  // 打开当前流程的历史版本
  const historyEv = (element: any) => {
    currentProcess.value = element;
    visibleHistory.value = !visibleHistory.value;
  };

  // keep-alive缓存树，防止创建完流程过后，回到当前窗口未刷新
  onActivated(() => {
    flowGroupListAll();
  });

  /**
   * 当组件被挂载到 DOM 后，执行回调函数
   */
  onMounted(() => {
    nextTick(() => {
      flowGroupListAll();
    });
  });

  // 父组件使用的话需要导出
  defineExpose({
    showAddInput,
    searchProcessEv: flowGroupListAll,
  });
</script>

<style scoped lang="scss">
  .list_group_container {
    // 同sortGroup一样的样式
    .group_list {
      border-radius: 4px;
      margin-bottom: 16px;
      box-shadow: var(--el-box-shadow-lighter);
      background-color: var(--el-bg-color);
      .group_header {
        height: 54px;
        //padding: 0px 16px 0px 12px;
        font-size: 16px;
        line-height: 24px;
        background-color: var(--el-fill-color-light);
        &_title {
          position: relative;
          font-family: PingFangSC-Medium;
          display: flex;
          align-items: center;
          &.disabled {
            color: var(--el-text-color-disabled);
          }
          .edit_line {
            display: inline-block;
            width: 200px;
            border: 1px solid var(--el-text-color-primary);
            visibility: hidden;
            height: 36px;
            position: absolute;
            left: -5px;
          }
          .edit_icon {
            right: -170px;
            visibility: hidden;
          }
          &:hover {
            .edit_line,
            .edit_icon {
              visibility: visible;
            }
          }
        }
        &_nameOperate {
          cursor: pointer;
        }
      }

      .group_body,
      .group_list_ul {
        box-sizing: border-box;
        padding: 0;
        //width: 1000px;
      }
      .group_item {
        padding: 8px 12px;
        &:not(.group_item-disabled):hover {
          background-color: var(--el-fill-color-lighter);
        }
        .group_itemIcon {
          flex-shrink: 0;
          margin-right: 8px;
          //height: 42px;
          //width: 42px;
          border-radius: 50%;
          overflow: hidden;
          //font-size: 42px;
          /*img {
					width: 100%;
					height: 100%;
					object-fit: cover;
				}*/
        }
        .group_itemLeft {
          padding-right: 8px;
        }
        .group_itemOperations {
          //cursor: pointer;
          .le-icon {
            flex-shrink: 0;
          }
        }
        .group_itemIntro {
          font-size: 14px;
          text-overflow: ellipsis;
          overflow: hidden;
          white-space: nowrap;
          line-height: 17px;
          font-family: PingFangSC-Regular;
        }
        .group_itemNameWrapper {
          justify-content: flex-start;
        }
        .group_itemName {
          max-width: 418px;
          font-size: 14px;
          text-overflow: ellipsis;
          overflow: hidden;
          white-space: nowrap;
          line-height: 16px;
          font-weight: 500;
          font-family: PingFangSC-Medium;
        }
      }
    }
    .ghost {
      opacity: 0.5;
      background: #c8ebfb;
    }
    .flip-list-move {
      transition: transform 0.5s;
    }
    .no-move {
      transition: transform 0s;
    }
  }
</style>
