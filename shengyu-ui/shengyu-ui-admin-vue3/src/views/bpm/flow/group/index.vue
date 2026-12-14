<template>
  <el-container class="flex-column-page-wrap group-container">
    <div class="ApprovalList">
      <!-- 工具栏 -->
      <div class="toolbar">
        <el-input
          v-model="keyword"
          class="toolbar__search"
          placeholder="搜索流程或分组"
          clearable
          :prefix-icon="Search"
          @blur="searchProcess"
          @clear="searchProcess"
          @keyup.enter="searchProcess"
        />
        <div class="toolbar__actions">
          <template v-if="!sortFlag">
            <el-button @click="addNewGroupEv">新建分组</el-button>
            <el-button @click="changeComponent">分组排序</el-button>
          </template>
          <template v-else>
            <el-button type="primary" plain :icon="CircleCheck" @click="changeComponent('sort')">完 成</el-button>
          </template>
          <el-button type="primary" :icon="Plus" @click="guideVisible = true">创建流程</el-button>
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
        <component :is="typeComponentMap[pageType]" ref="dyncComponent"/>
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
  </el-container>
</template>
<script lang="tsx" setup name="flow_group">
  import { ref } from 'vue';
  import { useRouter } from 'vue-router';
  import { ArrowRight, CircleCheck, Connection, Document, Operation, Plus, Search } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import flowGroup from '@/api/bpm/group';
  import SortGroup from './components/sortGroup.vue';
  import ListGroup from './components/listGroup.vue';
  import { ls } from '@/utils';
  import useFlowStore from '@/store/modules/flow';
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

  const changeComponent: (sort) => void = async (sort) => {
    sortFlag.value = !sortFlag.value;
    if (pageType.value === 1) {
      pageType.value = 2;
      return;
    }
    if (pageType.value === 2) {
      if (sort === 'sort' && dyncComponent.value?.exportSortData) {
        const data = dyncComponent.value.exportSortData();
        await flowGroup.flowGroupSortApi(data);
        ElMessage.success('分组排序已保存');
      }
      pageType.value = 1;
    }
  };

  const addNewGroupEv = () => {
    dyncComponent.value.showAddInput();
  };

  // 调用子组件的方法
  const searchProcess = async () => {
    await dyncComponent.value.searchProcessEv({ keyword: keyword.value });
  };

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

  // 工具栏：白色卡片，搜索左、按钮右
  .toolbar {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px 20px;
    background-color: var(--el-bg-color);
    border-radius: 8px;
    box-shadow: var(--el-box-shadow-lighter);
    margin-bottom: 16px;

    &__search {
      width: 260px;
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
