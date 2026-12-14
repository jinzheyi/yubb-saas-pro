<template>
  <div class="flex-column-page-wrap pageWrap launch-portal">
    <!-- 顶部：企业级个人审批工作台概览条 -->
    <div class="workbench-bar">
      <div class="workbench-stat workbench-stat--primary" @click="jumpOtherPage('待审批')">
        <div class="workbench-stat__icon">
          <LeIcon icon-class="icon-processInfo-lingdang" />
        </div>
        <div class="workbench-stat__body">
          <div class="workbench-stat__label">待我审批</div>
          <div class="workbench-stat__value">{{ countNum }}</div>
        </div>
      </div>

      <div class="workbench-stat" @click="jumpOtherPage('我的申请')">
        <div class="workbench-stat__icon">
          <LeIcon icon-class="icon-processInfo-tuiguangzhong" />
        </div>
        <div class="workbench-stat__body">
          <div class="workbench-stat__label">我发起的</div>
          <div class="workbench-stat__sub">查看审批进度</div>
        </div>
      </div>

      <div class="workbench-stat" @click="jumpOtherPage('我收到的')">
        <div class="workbench-stat__icon">
          <LeIcon icon-class="icon-processInfo-horn" />
        </div>
        <div class="workbench-stat__body">
          <div class="workbench-stat__label">抄送我的</div>
          <div class="workbench-stat__sub">知会与传阅</div>
        </div>
      </div>

      <div class="workbench-stat" @click="jumpOtherPage('已审批')">
        <div class="workbench-stat__icon">
          <LeIcon icon-class="icon-processInfo-wanjie" />
        </div>
        <div class="workbench-stat__body">
          <div class="workbench-stat__label">我已审批</div>
          <div class="workbench-stat__sub">历史办理记录</div>
        </div>
      </div>

      <div class="workbench-stat" @click="jumpOtherPage('草稿箱')">
        <div class="workbench-stat__icon workbench-stat__icon--amber">
          <el-icon><Document /></el-icon>
        </div>
        <div class="workbench-stat__body">
          <div class="workbench-stat__label">草稿箱</div>
          <div class="workbench-stat__value workbench-stat__value--sm">{{ draftList.length }}</div>
        </div>
      </div>
    </div>

    <!-- 搜索与分类筛选栏 -->
    <el-card class="box-card flex-column-page-wrap launch-directory" shadow="never">
      <div class="directory-toolbar">
        <el-input
          v-model="searchKeyword"
          class="directory-toolbar__search"
          placeholder="搜索审批流程名称或说明..."
          clearable
          :prefix-icon="Search"
        />
        <div class="directory-toolbar__pills">
          <button
            type="button"
            class="category-pill"
            :class="{ 'is-active': selectedCategory === 'ALL' }"
            @click="selectedCategory = 'ALL'"
          >
            全部 ({{ totalProcessCount }})
          </button>
          <button
            v-for="cat in startList"
            :key="cat.categoryId"
            type="button"
            class="category-pill"
            :class="{ 'is-active': selectedCategory === cat.categoryName }"
            @click="selectedCategory = cat.categoryName"
          >
            {{ cat.categoryName }} ({{ (cat.processList || []).length }})
          </button>
        </div>
      </div>

      <!-- 流程目录 -->
      <el-scrollbar class="directory-scroll">
        <el-empty v-if="!filteredStartList.length" description="暂无匹配的审批流程" />
        <div v-else class="category-sections">
          <section v-for="item in filteredStartList" :key="item.categoryId" class="category-section">
            <div class="category-section__header">
              <span class="category-section__title">{{ item.categoryName }}</span>
              <span class="category-section__count">{{ (item.processList || []).length }} 项</span>
            </div>
            <el-row :gutter="16">
              <el-col
                v-for="proc in item.processList"
                :key="proc.processId"
                :xs="24"
                :sm="12"
                :md="8"
                :lg="6"
                :xl="6"
                class="mb-4"
              >
                <div class="process-card" @click="testEv(proc)">
                  <div class="process-card__icon">
                    <LeIcon :icon-class="`${flowIconPrefix}${proc.processIcon}`" />
                  </div>
                  <div class="process-card__content">
                    <div class="process-card__title" :title="proc.processName">{{ proc.processName }}</div>
                    <div class="process-card__desc" :title="proc.remark || '点击填写并提交审批'">
                      {{ proc.remark || '点击填写并提交审批' }}
                    </div>
                  </div>
                  <div class="process-card__arrow">
                    <el-icon><ArrowRight /></el-icon>
                  </div>
                </div>
              </el-col>
            </el-row>
          </section>
        </div>
      </el-scrollbar>
    </el-card>

    <!-- 发起填报抽屉 -->
    <ItemDrawer v-if="drawerVisible" v-model="drawerVisible" :record="record" />

    <!-- 草稿箱抽屉 -->
    <el-drawer v-model="draftsVisible" title="我的暂存草稿" size="520px" append-to-body>
      <div v-loading="draftLoading">
        <el-empty v-if="!draftList.length" description="暂无暂存草稿" />
        <div v-else class="draft-list">
          <div v-for="draft in draftList" :key="draft.instanceId" class="draft-item" @click="openDraftDetail(draft)">
            <div class="draft-item__main">
              <div class="draft-item__title">{{ draft.processName || '未命名流程' }}</div>
              <div class="draft-item__meta">保存于 {{ draft.createTime || '-' }}</div>
            </div>
            <el-button type="primary" link>继续填写</el-button>
          </div>
        </div>
      </div>
    </el-drawer>
  </div>
</template>

<script setup name="flow_modal">
  import { computed, onMounted, ref } from 'vue';
  import { useRouter } from 'vue-router';
  import { ArrowRight, Document, Search } from '@element-plus/icons-vue';
  import ItemDrawer from './ItemDrawer.vue';
  import model from '@/api/bpm/process';
  import { countTaskApi, processTaskPageMyApplicationApi } from '@/api/bpm/processTask';
  import { flowIconPrefix } from '@/utils/index';

  const router = useRouter();
  const searchKeyword = ref('');
  const selectedCategory = ref('ALL');
  const startList = ref([]);
  const drawerVisible = ref(false);
  const record = ref({});
  const countNum = ref(0);

  const draftsVisible = ref(false);
  const draftLoading = ref(false);
  const draftList = ref([]);

  const totalProcessCount = computed(() =>
    startList.value.reduce((sum, cat) => sum + (cat.processList?.length || 0), 0)
  );

  const filteredStartList = computed(() => {
    const kw = searchKeyword.value.trim().toLowerCase();
    return startList.value
      .filter((cat) => selectedCategory.value === 'ALL' || cat.categoryName === selectedCategory.value)
      .map((cat) => {
        const list = (cat.processList || []).filter((p) => {
          if (!kw) return true;
          return (
            String(p.processName || '').toLowerCase().includes(kw) ||
            String(p.remark || '').toLowerCase().includes(kw)
          );
        });
        return { ...cat, processList: list };
      })
      .filter((cat) => cat.processList.length > 0);
  });

  const listEv = async () => {
    try {
      const res = await model.launchProcessListApi();
      startList.value = res || [];
    } catch (e) {
      console.error(e);
    }
  };

  const getCountTask = async () => {
    try {
      const count = await countTaskApi();
      countNum.value = count || 0;
    } catch (e) {
      console.error(e);
    }
  };

  const loadDrafts = async () => {
    draftLoading.value = true;
    try {
      const res = await processTaskPageMyApplicationApi({
        page: 1,
        pageSize: 50,
        data: { instanceState: -1 },
      });
      draftList.value = res?.records || res?.list || [];
    } catch (e) {
      console.error(e);
    } finally {
      draftLoading.value = false;
    }
  };

  const openDraftsDrawer = () => {
    draftsVisible.value = true;
    loadDrafts();
  };

  const openDraftDetail = (draft) => {
    draftsVisible.value = false;
    router.push({
      path: '/bpm/my-application',
      query: { instanceId: draft.instanceId, taskId: draft.taskId, instanceState: -1 },
    });
  };

  const jumpOtherPage = (item) => {
    const tabMap = {
      待审批: 'pendingApproval',
      我的申请: 'myApplication',
      我收到的: 'myReceived',
      已审批: 'approved',
      草稿箱: 'draft',
    };
    const tab = tabMap[item];
    if (tab) {
      router.push({ path: '/bpm/center', query: { tab } });
    }
  };

  const testEv = (proc) => {
    record.value = proc;
    drawerVisible.value = true;
  };

  onMounted(() => {
    listEv();
    getCountTask();
    loadDrafts();
  });
</script>

<style scoped lang="scss">
  .launch-portal {
    gap: 16px;
    background: var(--ai-canvas, var(--el-bg-color-page));
  }

  .workbench-bar {
    display: grid;
    grid-template-columns: repeat(5, minmax(0, 1fr));
    gap: 12px;
  }

  @media (max-width: 1024px) {
    .workbench-bar {
      grid-template-columns: repeat(2, minmax(0, 1fr));
    }
  }

  .workbench-stat {
    display: flex;
    align-items: center;
    gap: 14px;
    padding: 16px 18px;
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 12px;
    background: var(--ai-surface, var(--el-bg-color));
    cursor: pointer;
    transition: border-color 180ms ease, box-shadow 180ms ease, transform 180ms ease;

    &:hover {
      border-color: var(--ai-primary, var(--el-color-primary));
      box-shadow: var(--ai-shadow-card);
      transform: translateY(-1px);
    }

    &--primary {
      background: linear-gradient(135deg, #eef2ff 0%, #ffffff 100%);
      border-color: #c7d2fe;
    }

    &__icon {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 42px;
      height: 42px;
      border-radius: 10px;
      background: var(--ai-primary-soft, #eef2ff);
      color: var(--ai-primary, var(--el-color-primary));
      font-size: 20px;
      flex-shrink: 0;

      &--amber {
        background: #fffbeb;
        color: #d97706;
      }
    }

    &__body {
      min-width: 0;
    }

    &__label {
      font-size: 13px;
      font-weight: 500;
      color: var(--ai-text, var(--el-text-color-regular));
    }

    &__value {
      margin-top: 2px;
      font-size: 24px;
      font-weight: 700;
      line-height: 1.2;
      color: var(--ai-text-strong, var(--el-text-color-primary));

      &--sm {
        font-size: 20px;
      }
    }

    &__sub {
      margin-top: 4px;
      font-size: 12px;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
    }
  }

  .launch-directory {
    flex: 1;
    min-height: 0;
    overflow: hidden;

    :deep(.el-card__body) {
      display: flex;
      flex-direction: column;
      height: 100%;
      padding: 20px 24px !important;
      box-sizing: border-box;
    }
  }

  .directory-toolbar {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 14px;
    padding-bottom: 16px;
    margin-bottom: 16px;
    border-bottom: 1px solid var(--ai-border, var(--el-border-color-lighter));

    &__search {
      width: 280px;
      flex-shrink: 0;
    }

    &__pills {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
    }
  }

  .category-pill {
    padding: 6px 14px;
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 999px;
    background: var(--ai-canvas, #f6f7fb);
    color: var(--ai-text, var(--el-text-color-regular));
    font-size: 13px;
    font-weight: 500;
    cursor: pointer;
    transition: all 160ms ease;

    &:hover {
      border-color: var(--ai-primary, var(--el-color-primary));
      color: var(--ai-primary, var(--el-color-primary));
    }

    &.is-active {
      border-color: var(--ai-primary, var(--el-color-primary));
      background: var(--ai-primary, var(--el-color-primary));
      color: #fff;
    }
  }

  .directory-scroll {
    flex: 1;
    min-height: 0;
  }

  .category-sections {
    display: flex;
    flex-direction: column;
    gap: 20px;
    padding-right: 4px;
  }

  .category-section {
    &__header {
      display: flex;
      align-items: center;
      gap: 8px;
      margin-bottom: 12px;
    }

    &__title {
      font-size: 15px;
      font-weight: 600;
      color: var(--ai-text-strong, var(--el-text-color-primary));
    }

    &__count {
      font-size: 12px;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
    }
  }

  .process-card {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px 16px;
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 12px;
    background: var(--ai-surface, var(--el-bg-color));
    cursor: pointer;
    transition: border-color 180ms ease, box-shadow 180ms ease, transform 180ms ease;

    &:hover {
      border-color: var(--ai-primary, var(--el-color-primary));
      box-shadow: 0 6px 18px rgb(79 70 229 / 8%);
      transform: translateY(-2px);

      .process-card__arrow {
        opacity: 1;
        transform: translateX(0);
        color: var(--ai-primary, var(--el-color-primary));
      }
    }

    &__icon {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 44px;
      height: 44px;
      border-radius: 10px;
      background: var(--ai-primary-soft, #eef2ff);
      color: var(--ai-primary, var(--el-color-primary));
      font-size: 28px;
      flex-shrink: 0;
    }

    &__content {
      flex: 1;
      min-width: 0;
    }

    &__title {
      font-size: 14.5px;
      font-weight: 600;
      color: var(--ai-text-strong, var(--el-text-color-primary));
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__desc {
      margin-top: 4px;
      font-size: 12.5px;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__arrow {
      opacity: 0;
      transform: translateX(-4px);
      transition: opacity 160ms ease, transform 160ms ease;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
      flex-shrink: 0;
    }
  }

  .draft-list {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .draft-item {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 14px 16px;
    border: 1px solid var(--ai-border, var(--el-border-color-lighter));
    border-radius: 10px;
    cursor: pointer;
    transition: border-color 160ms ease, background-color 160ms ease;

    &:hover {
      border-color: var(--ai-primary, var(--el-color-primary));
      background: var(--ai-primary-soft, #eef2ff);
    }

    &__title {
      font-size: 14px;
      font-weight: 600;
      color: var(--ai-text-strong, var(--el-text-color-primary));
    }

    &__meta {
      margin-top: 4px;
      font-size: 12px;
      color: var(--ai-text-muted, var(--el-text-color-secondary));
    }
  }
</style>
