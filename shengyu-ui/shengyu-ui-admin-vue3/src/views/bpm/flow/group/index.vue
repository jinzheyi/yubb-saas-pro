<template>
  <el-container class="flex-column-page-wrap group-container">
    <div class="ApprovalList">
      <!-- 工具栏与企业级筛选 -->
      <div class="toolbar-panel">
        <div class="toolbar">
          <div class="toolbar__title-block">
            <div class="toolbar__title">流程模型管理</div>
            <div class="toolbar__subtitle">按业务分组与流程类型统一治理审批模板，支持拖拽排序与多版本控制</div>
          </div>
          <div class="toolbar__actions">
            <template v-if="!sortFlag">
              <el-button @click="matrixManagerVisible = true">审批矩阵</el-button>
              <el-button @click="dataSourceVisible = true">数据源</el-button>
              <el-button @click="workCalendarVisible = true">工作日历</el-button>
              <el-button @click="addNewGroupEv">新建分组</el-button>
              <el-button @click="changeComponent">分组排序</el-button>
            </template>
            <template v-else>
              <el-button type="primary" plain :icon="CircleCheck" @click="changeComponent('sort')">完 成</el-button>
            </template>
            <el-button type="primary" :icon="Plus" @click="guideVisible = true">创建流程</el-button>
          </div>
        </div>

        <div v-if="!sortFlag" class="filter-bar">
          <div class="type-tabs">
            <button
              v-for="tab in typeTabs"
              :key="tab.value"
              type="button"
              class="type-tab"
              :class="{ 'is-active': filterType === tab.value }"
              @click="filterType = tab.value"
            >
              <span>{{ tab.label }}</span>
              <span class="type-tab__count">{{ modelCounts[tab.value] ?? 0 }}</span>
            </button>
          </div>

          <div class="filter-bar__right">
            <el-select v-model="filterState" class="filter-state-select" placeholder="状态筛选">
              <el-option label="全部状态" value="all" />
              <el-option label="启用中" value="enabled" />
              <el-option label="已停用" value="disabled" />
            </el-select>
            <el-input
              v-model="keyword"
              class="toolbar__search"
              placeholder="搜索流程名称、Key 或分组"
              clearable
              :prefix-icon="Search"
              @blur="searchProcess"
              @clear="searchProcess"
              @keyup.enter="searchProcess"
            />
          </div>
        </div>
      </div>

      <!-- 提示条 -->
      <el-alert
        v-if="ls.get('tipFlag')"
        title="长按流程或分组可拖拽排序"
        type="info"
        show-icon
        :closable="true"
        class="tip-alert"
        @close="ls.set('tipFlag', false)"
      />

      <!-- 内容区 -->
      <div class="content-area">
        <component
          :is="typeComponentMap[pageType]"
          ref="dyncComponent"
          :filter-type="filterType"
          :filter-state="filterState"
          @counts-change="handleCountsChange"
          @reset-filter="resetFilters"
        />
      </div>
    </div>

    <!-- 创建流程引导弹窗 -->
    <el-dialog v-model="guideVisible" title="选择要创建的流程类型" width="840px" destroy-on-close append-to-body>
      <p class="guide-subtitle">请根据业务单据来源选择对应的流程模式，发布后将按模式自动生效</p>
      <div class="guide-grid">
        <div
          v-for="item in processTypeGuides"
          :key="item.type"
          class="guide-card"
          @click="handleSelectProcessType(item.type)"
        >
          <div class="guide-card__top">
            <div class="guide-card__icon" :style="{ background: item.bg, color: item.color }">
              <el-icon :size="22"><component :is="item.icon" /></el-icon>
            </div>
            <el-tag :type="item.tagType" size="small" effect="light" round>{{ item.badge }}</el-tag>
          </div>
          <div class="guide-card__title">{{ item.title }}</div>
          <div class="guide-card__desc">{{ item.desc }}</div>
          <ul class="guide-card__points">
            <li v-for="pt in item.points" :key="pt">{{ pt }}</li>
          </ul>
          <div class="guide-card__action">
            <span>立即创建</span>
            <el-icon><ArrowRight /></el-icon>
          </div>
        </div>
      </div>
    </el-dialog>
    <MatrixManagerDrawer v-model="matrixManagerVisible" />
    <WorkCalendarDialog v-model="workCalendarVisible" />
    <DataSourceManagerDrawer v-model="dataSourceVisible" />
  </el-container>
</template>
<script lang="tsx" setup>
  defineOptions({ name: 'BpmGroup' })
  import { ref, watch } from 'vue';
  import { useRouter } from 'vue-router';
  import { debounce } from 'lodash-es';
  import { ArrowRight, CircleCheck, Connection, Document, Operation, Plus, Search } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import flowGroup from '@/api/bpm/group';
  import SortGroup from './components/sortGroup.vue';
  import ListGroup from './components/listGroup.vue';
  import MatrixManagerDrawer from '@/components/flowComponents/scWorkflow/components/MatrixManagerDrawer.vue';
  import WorkCalendarDialog from './components/WorkCalendarDialog.vue';
  import DataSourceManagerDrawer from '@/components/flowComponents/scWorkflow/components/DataSourceManagerDrawer.vue';
  import { ls } from '@/utils';
  import useFlowStore from '@/store/modules/flow';

  const matrixManagerVisible = ref(false);
  const workCalendarVisible = ref(false);
  const dataSourceVisible = ref(false);
  const router = useRouter();
  const flowStore = useFlowStore();
  const guideVisible = ref(false);
  const processTypeGuides = [
    {
      type: 'main',
      title: '自主审批流程',
      badge: '推荐 · 零代码',
      tagType: 'primary',
      icon: Document,
      color: '#4f46e5',
      bg: '#eef2ff',
      desc: '适用于请假、报销、用印、加班等日常行政与人事审批。',
      points: ['在线拖拽设计表单', '发布至员工「发起申请」门户'],
    },
    {
      type: 'business',
      title: '业务关联流程',
      badge: '对接业务单据',
      tagType: 'success',
      icon: Operation,
      color: '#059669',
      bg: '#ecfdf5',
      desc: '适用于订单、合同、采购等已开发系统模块的业务单据审批。',
      points: ['绑定已有业务表单', '通过唯一 Key 由业务接口触发'],
    },
    {
      type: 'child',
      title: '公共子流程',
      badge: '节点复用片段',
      tagType: 'warning',
      icon: Connection,
      color: '#d97706',
      bg: '#fffbeb',
      desc: '适用于法务合规审查、财务核验等跨流程复用的通用审批片段。',
      points: ['不单独出现在发起门户', '在主流程「子流程节点」中挂载'],
    },
  ];

  const sortFlag = ref(false);
  const dyncComponent = ref(); // 实例化子组件
  const typeComponentMap = {
    1: ListGroup,
    2: SortGroup,
  };
  const pageType = ref(1);
  const keyword = ref('');
  const filterType = ref<'all' | 'main' | 'business' | 'child'>('all');
  const filterState = ref<'all' | 'enabled' | 'disabled'>('all');
  const modelCounts = ref<Record<string, number>>({
    all: 0,
    main: 0,
    business: 0,
    child: 0,
  });

  const typeTabs = [
    { label: '全部模型', value: 'all' },
    { label: '自主审批', value: 'main' },
    { label: '业务流程', value: 'business' },
    { label: '公共子流程', value: 'child' },
  ] as const;

  const handleCountsChange = (counts: Record<string, number>) => {
    modelCounts.value = counts;
  };

  const resetFilters = () => {
    filterType.value = 'all';
    filterState.value = 'all';
    if (keyword.value) {
      keyword.value = '';
      searchProcess();
    }
  };

  const changeComponent: (sort?: any) => Promise<void> = async (sort) => {
    if (pageType.value === 1) {
      sortFlag.value = true;
      pageType.value = 2;
      return;
    }
    if (pageType.value === 2) {
      try {
        if (sort === 'sort' && dyncComponent.value?.exportSortData) {
          const data = dyncComponent.value.exportSortData();
          if (Array.isArray(data) && data.length > 0) {
            await flowGroup.flowGroupSortApi(data);
            ElMessage.success('分组排序已保存');
          }
        }
        sortFlag.value = false;
        pageType.value = 1;
      } catch (e: any) {
        ElMessage.error(e?.message || e?.msg || '分组排序保存失败，请重试');
      }
    }
  };

  const addNewGroupEv = () => {
    dyncComponent.value.showAddInput();
  };

  // 输入关键字防抖搜索，避免每次按键都触发列表查询；回车/失焦/清空仍立即搜索
  const debouncedSearch = debounce(() => {
    searchProcess();
  }, 350);

  // 调用子组件的方法
  const searchProcess = async () => {
    debouncedSearch.cancel();
    await dyncComponent.value?.searchProcessEv({ keyword: keyword.value });
  };

  watch(keyword, () => {
    debouncedSearch();
  });

  const handleSelectProcessType = (type: string) => {
    guideVisible.value = false;
    createProcessEv(type);
  };

  const createProcessEv = async (url: string) => {
    flowStore.reset();
    const target = { path: '/bpm/create', query: { type: url } };
    try {
      await router.push(target);
    } catch (err) {
      // 兜底：当热更新或动态分片失效导致路由懒加载失败时，直接整页跳转以恢复
      console.error('[createProcessEv] router.push failed, falling back to full navigation:', err);
      window.location.assign(router.resolve(target).href);
    }
  };
</script>
<style scoped lang="scss">
  .group-container {
    background-color: var(--el-bg-color-page);
    overflow-y: auto;
  }

  .ApprovalList {
    padding: 20px 24px;
  }

  // 工具栏卡片：标题区 + 分段筛选条
  .toolbar-panel {
    background-color: var(--el-bg-color);
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    box-shadow: 0 1px 3px rgb(15 23 42 / 4%);
    padding: 16px 20px;
    margin-bottom: 16px;
  }

  .toolbar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    flex-wrap: wrap;

    &__title-block {
      min-width: 0;
    }

    &__title {
      font-size: 16px;
      font-weight: 600;
      color: #0f172a;
      line-height: 22px;
    }

    &__subtitle {
      margin-top: 2px;
      font-size: 12.5px;
      color: #64748b;
    }

    &__search {
      width: 240px;
      flex-shrink: 0;
    }

    &__actions {
      margin-left: auto;
      display: flex;
      align-items: center;
      gap: 8px;

      // 消除 el-button 默认左 margin
      .el-button + .el-button {
        margin-left: 0;
      }
    }
  }

  .filter-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    flex-wrap: wrap;
    margin-top: 14px;
    padding-top: 14px;
    border-top: 1px solid #f1f4f9;

    &__right {
      display: flex;
      align-items: center;
      gap: 10px;
    }
  }

  .type-tabs {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    padding: 3px;
    background: #f1f5f9;
    border-radius: 9px;
  }

  .type-tab {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    border: none;
    border-radius: 7px;
    background: transparent;
    color: #475569;
    font-size: 13px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 150ms ease, color 150ms ease, box-shadow 150ms ease;

    &__count {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      min-width: 18px;
      height: 18px;
      padding: 0 5px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 600;
      background: rgb(15 23 42 / 6%);
      color: #64748b;
    }

    &:hover:not(.is-active) {
      color: #0f172a;
    }

    &.is-active {
      background: #fff;
      color: var(--el-color-primary);
      box-shadow: 0 1px 2px rgb(15 23 42 / 8%);

      .type-tab__count {
        background: rgb(79 70 229 / 12%);
        color: var(--el-color-primary);
      }
    }
  }

  .filter-state-select {
    width: 116px;
  }

  // 提示条收窄，降低视觉权重
  .tip-alert {
    margin-bottom: 16px;
  }

  .guide-subtitle {
    margin: 0 0 18px;
    font-size: 13px;
    color: var(--ai-text, var(--el-text-color-secondary));
  }

  .guide-grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 16px;
  }

  .guide-card {
    display: flex;
    flex-direction: column;
    padding: 20px;
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 12px;
    background: var(--ai-surface, var(--el-bg-color));
    cursor: pointer;
    transition: border-color 180ms ease, box-shadow 180ms ease, transform 180ms ease;

    &:hover {
      border-color: var(--ai-primary, var(--el-color-primary));
      box-shadow: 0 8px 24px rgb(79 70 229 / 10%);
      transform: translateY(-2px);

      .guide-card__action {
        color: var(--ai-primary, var(--el-color-primary));
      }
    }

    &__top {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-bottom: 14px;
    }

    &__icon {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 42px;
      height: 42px;
      border-radius: 10px;
    }

    &__title {
      margin-bottom: 8px;
      font-size: 16px;
      font-weight: 600;
      color: var(--ai-text-strong, var(--el-text-color-primary));
    }

    &__desc {
      margin-bottom: 14px;
      font-size: 13px;
      line-height: 1.55;
      color: var(--ai-text, var(--el-text-color-regular));
      min-height: 40px;
    }

    &__points {
      margin: 0 0 16px;
      padding-left: 16px;
      font-size: 12.5px;
      line-height: 1.8;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
    }

    &__action {
      margin-top: auto;
      display: flex;
      align-items: center;
      gap: 4px;
      font-size: 13px;
      font-weight: 600;
      color: var(--ai-text-strong, var(--el-text-color-primary));
      transition: color 180ms ease;
    }
  }

  // 内容区
  .content-area {
    // 留给子组件自然展开
  }
</style>
