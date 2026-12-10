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
          <el-tooltip content="关联业务逻辑执行的审批流程" placement="bottom" effect="light">
            <el-button type="primary" :icon="Plus" @click="createProcessEv('business')">创建业务审批</el-button>
          </el-tooltip>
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
  </el-container>
</template>
<script lang="tsx" setup name="flow_group">
  import { ref } from 'vue';
  import { CircleCheck, Plus, Search } from '@element-plus/icons-vue';
  import SortGroup from './components/sortGroup.vue';
  import ListGroup from './components/listGroup.vue';
  import router from '@/router';
  import { ls } from '@/utils';
  import useFlowStore from '@/store/modules/flow';
  const flowStore = useFlowStore();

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
      // 无效代码
      // if (sort) {
      // 	const data = dyncComponent.value.exportSortData()
      // 	await flowGroup.flowGroupSortApi(data)
      // }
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

  const createProcessEv = (url) => {
    flowStore.$reset();
    setTimeout(() => {
      router.push('/bpm/create?type=' + url);
    }, 0);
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
    border-radius: 6px;
  }

  // 内容区
  .content-area {
    // 留给子组件自然展开
  }
</style>
