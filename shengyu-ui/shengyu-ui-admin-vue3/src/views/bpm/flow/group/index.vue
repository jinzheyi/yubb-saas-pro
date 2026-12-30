<template>
  <el-container class="flex-column-page-wrap group-container">
    <div class="ApprovalList">
      <!-- 工具栏与企业级筛选 -->
      <div class="toolbar-panel">
        <div class="toolbar">
          <div class="toolbar__title-block">
            <div class="toolbar__title">{{ $t('bpm.k0902') }}</div>
            <div class="toolbar__subtitle">{{ $t('bpm.k0674') }}</div>
          </div>
          <div class="toolbar__actions">
            <template v-if="!sortFlag">
              <el-button @click="matrixManagerVisible = true">{{ $t('bpm.k0473') }}</el-button>
              <el-button @click="dataSourceVisible = true">{{ $t('bpm.k0742') }}</el-button>
              <el-button @click="workCalendarVisible = true">{{ $t('bpm.k0502') }}</el-button>
              <el-button @click="addNewGroupEv">{{ $t('bpm.k0764') }}</el-button>
              <el-button @click="changeComponent">{{ $t('bpm.k0213') }}</el-button>
            </template>
            <template v-else>
              <el-button type="primary" plain :icon="CircleCheck" @click="changeComponent('sort')">{{ $t('bpm.k0438') }}</el-button>
            </template>
            <el-button type="primary" :icon="Plus" @click="guideVisible = true">{{ $t('bpm.k0221') }}</el-button>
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
            <el-select v-model="filterState" class="filter-state-select" :placeholder="$t('bpm.k0964')">
              <el-option :label="$t('bpm.k0185')" value="all" />
              <el-option :label="$t('bpm.k0348')" value="enabled" />
              <el-option :label="$t('bpm.k0508')" value="disabled" />
            </el-select>
            <el-input
              v-model="keyword"
              class="toolbar__search"
              :placeholder="$t('bpm.k0712')"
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
        :title="$t('bpm.k1442')"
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
    <el-dialog v-model="guideVisible" :title="$t('bpm.k1402')" width="840px" destroy-on-close append-to-body>
      <p class="guide-subtitle">{{ $t('bpm.k1214') }}</p>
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
            <span>{{ $t('bpm.k1025') }}</span>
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
  import { computed, ref, watch } from 'vue';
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
import { bt } from '@/utils/bpmI18n'

  const matrixManagerVisible = ref(false);
  const workCalendarVisible = ref(false);
  const dataSourceVisible = ref(false);
  const router = useRouter();
  const flowStore = useFlowStore();
  const guideVisible = ref(false);
  const processTypeGuides = computed(() => [
    {
      type: 'main',
      title: bt('bpm.k1082'),
      badge: bt('bpm.k0688'),
      tagType: 'primary',
      icon: Document,
      color: 'var(--el-color-primary)',
      bg: 'var(--el-color-primary-light-9)',
      desc: bt('bpm.k1368'),
      points: [bt('bpm.guideMainPt1'), bt('bpm.guideMainPt2')],
    },
    {
      type: 'business',
      title: bt('bpm.k0078'),
      badge: bt('bpm.k0484'),
      tagType: 'success',
      icon: Operation,
      color: 'var(--el-color-success)',
      bg: 'var(--el-color-success-light-9)',
      desc: bt('bpm.k1367'),
      points: [bt('bpm.guideBizPt1'), bt('bpm.guideBizPt2')],
    },
    {
      type: 'child',
      title: bt('bpm.k0187'),
      badge: bt('bpm.k1108'),
      tagType: 'warning',
      icon: Connection,
      color: 'var(--el-color-warning)',
      bg: 'var(--el-color-warning-light-9)',
      desc: bt('bpm.k1366'),
      points: [bt('bpm.guideChildPt1'), bt('bpm.guideChildPt2')],
    },
  ]);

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

  const typeTabs = computed(() => [
    { label: bt('bpm.k0183'), value: 'all' },
    { label: bt('bpm.k1081'), value: 'main' },
    { label: bt('bpm.k0083'), value: 'business' },
    { label: bt('bpm.k0187'), value: 'child' },
  ] as const);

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
            ElMessage.success(bt('bpm.k0214'));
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
    border: 1px solid var(--el-border-color-lighter);
    border-radius: 12px;
    box-shadow: var(--el-box-shadow-lighter);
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
      color: var(--el-text-color-primary);
      line-height: 22px;
    }

    &__subtitle {
      margin-top: 2px;
      font-size: 12.5px;
      color: var(--el-text-color-secondary);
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
    border-top: 1px solid var(--el-border-color-lighter);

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
    background: var(--el-fill-color-light);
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
    color: var(--el-text-color-regular);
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
      background: var(--el-fill-color-darker);
      color: var(--el-text-color-secondary);
    }

    &:hover:not(.is-active) {
      color: var(--el-text-color-primary);
    }

    &.is-active {
      background: var(--el-bg-color-overlay);
      color: var(--el-color-primary);
      box-shadow: var(--el-box-shadow-lighter);

      .type-tab__count {
        background: var(--el-color-primary-light-9);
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
