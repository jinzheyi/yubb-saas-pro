<template>
  <div class="process-center-page">
    <!-- 顶部全宽统一导航栏（发起流程置顶，所有 Tab 配备精美图标与实时徽标） -->
    <header class="center-top-header">
      <el-tabs v-model="activeTab" class="center-tabs" @tab-change="handleTabChange">
        <el-tab-pane name="launch">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--indigo"><Promotion /></el-icon>
              <span>发起流程</span>
              <span class="tab-pill tab-pill--indigo">{{ totalLaunchCount }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="pendingApproval">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--rose"><Bell /></el-icon>
              <span>待我审批</span>
              <span :class="['tab-pill', pendingCount > 0 ? 'tab-pill--danger' : 'tab-pill--muted']">
                {{ pendingCount }}
              </span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="myApplication">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--blue"><Tickets /></el-icon>
              <span>我发起的</span>
              <span class="tab-pill tab-pill--blue">{{ tabCounts.myApplication }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="myReceived">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--violet"><Message /></el-icon>
              <span>抄送我的</span>
              <span class="tab-pill tab-pill--violet">{{ tabCounts.myReceived }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="approved">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--emerald"><CircleCheck /></el-icon>
              <span>我已审批</span>
              <span class="tab-pill tab-pill--emerald">{{ tabCounts.approved }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="draft">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--amber"><Document /></el-icon>
              <span>草稿箱</span>
              <span :class="['tab-pill', draftList.length > 0 ? 'tab-pill--amber' : 'tab-pill--muted']">
                {{ draftList.length }}
              </span>
            </span>
          </template>
        </el-tab-pane>
      </el-tabs>

      <div class="center-top-header__right">
        <el-button
          v-if="activeTab !== 'launch'"
          type="primary"
          size="small"
          :icon="Plus"
          class="quick-launch-btn"
          @click="switchToLaunch"
        >
          发起流程
        </el-button>
        <span v-else class="launch-total-pill">
          共 {{ totalLaunchCount }} 个可用流程
        </span>
      </div>
    </header>

    <!-- 发起流程 Tab：全宽纯净发起目录（不展示左侧我发起过的流程） -->
    <section v-if="activeTab === 'launch'" v-loading="launchLoading" class="launch-workspace">
      <div class="launch-toolbar">
        <el-input
          v-model="launchKeyword"
          class="launch-toolbar__search"
          placeholder="搜索审批流程名称、说明或分组..."
          clearable
          :prefix-icon="Search"
        />
        <div class="launch-toolbar__pills">
          <button
            type="button"
            class="category-pill"
            :class="{ 'is-active': selectedLaunchCategory === 'ALL' }"
            @click="selectedLaunchCategory = 'ALL'"
          >
            全部 ({{ totalLaunchCount }})
          </button>
          <button
            v-for="cat in launchCategories"
            :key="cat.categoryId"
            type="button"
            class="category-pill"
            :class="{ 'is-active': selectedLaunchCategory === cat.categoryName }"
            @click="selectedLaunchCategory = cat.categoryName"
          >
            {{ cat.categoryName }} ({{ (cat.processList || []).length }})
          </button>
        </div>
        <span class="launch-toolbar__tip">点击任意审批模板即可填写表单并发起申请</span>
      </div>

      <el-scrollbar class="launch-scroll">
        <el-empty v-if="!launchLoading && !filteredLaunchCategories.length" description="暂无匹配的审批流程" :image-size="88" />
        <div v-else class="category-sections">
          <section v-for="cat in filteredLaunchCategories" :key="cat.categoryId" class="category-section">
            <div class="category-section__header">
              <span class="category-section__title">{{ cat.categoryName }}</span>
              <span class="category-section__count">{{ (cat.processList || []).length }} 项</span>
            </div>
            <div class="launch-card-grid">
              <div
                v-for="proc in cat.processList"
                :key="proc.processId"
                class="launch-process-card"
                @click="openLaunchDrawer(proc)"
              >
                <div class="launch-process-card__icon">
                  <LeIcon :icon-class="`${flowIconPrefix}${proc.processIcon || 'approval'}`" />
                </div>
                <div class="launch-process-card__body">
                  <div class="launch-process-card__title" :title="proc.processName">{{ proc.processName }}</div>
                  <div class="launch-process-card__desc" :title="proc.remark || '点击填写并提交审批'">
                    {{ proc.remark || '点击填写并提交审批' }}
                  </div>
                </div>
                <div class="launch-process-card__cta">
                  <span>发起</span>
                  <el-icon><ArrowRight /></el-icon>
                </div>
              </div>
            </div>
          </section>
        </div>
      </el-scrollbar>
    </section>

    <!-- 办理列表 Tabs：左侧我发起过的流程 + 右侧全宽业务数据表格 -->
    <div v-else class="center-workspace">
      <aside :class="['process-center-sidebar', { 'is-collapsed': sidebarCollapsed }]">
        <div class="sidebar-header">
          <span v-if="!sidebarCollapsed" class="sidebar-title">我发起过的流程</span>
          <el-tooltip :content="sidebarCollapsed ? '展开左侧面板' : '收起左侧面板'" placement="right">
            <el-button link class="collapse-btn" @click="sidebarCollapsed = !sidebarCollapsed">
              <el-icon :size="16">
                <DArrowRight v-if="sidebarCollapsed" />
                <DArrowLeft v-else />
              </el-icon>
            </el-button>
          </el-tooltip>
        </div>

        <template v-if="!sidebarCollapsed">
          <div class="sidebar-search">
            <el-input v-model="keyword" placeholder="搜索我发起过的流程业务..." clearable size="small" :prefix-icon="Search" />
          </div>

          <el-scrollbar class="sidebar-list">
            <div v-loading="initiatedLoading" class="space-y-2 px-3 pb-3">
              <el-empty v-if="!filteredModels.length" description="暂无发起过的流程业务" :image-size="56" />

              <div
                v-for="item in filteredModels"
                :key="item.processId || item.processName"
                :class="['launch-item', { 'is-active': selectedModelName === item.processName }]"
                @click="toggleInitiatedModel(item.processName)"
              >
                <div class="launch-item__icon">
                  <LeIcon :icon-class="`${flowIconPrefix}${item.processIcon || 'approval'}`" />
                </div>
                <div class="min-w-0 flex-1">
                  <div class="truncate text-[13px] font-medium text-slate-700">{{ item.processName }}</div>
                  <div class="truncate text-[11px] text-slate-400">已发起 {{ item.count }} 次</div>
                </div>
              </div>
            </div>
          </el-scrollbar>

          <div class="sidebar-footer">
            <el-button link type="primary" size="small" @click="switchToLaunch">去发起新申请 →</el-button>
          </div>
        </template>
      </aside>

      <main class="process-center-main">
        <div class="center-body">
          <!-- 非草稿箱：平铺展示丰富流程业务数据表格 -->
          <template v-if="activeTab !== 'draft'">
            <div class="toolbar-row">
              <el-input
                v-model="filterForm.processName"
                placeholder="流程业务名称"
                clearable
                style="width: 200px"
                @keyup.enter="handleSearch"
              />
              <el-input
                v-if="activeTab !== 'myApplication'"
                v-model="filterForm.createBy"
                placeholder="发起人"
                clearable
                style="width: 150px"
                @keyup.enter="handleSearch"
              />
              <el-select v-model="filterForm.instanceState" placeholder="流程状态" clearable style="width: 150px" @change="handleSearch">
                <el-option v-for="op in INSTANCE_STATE_OPTIONS" :key="op.value" :label="op.label" :value="op.value" />
              </el-select>
              <el-button type="primary" :icon="Search" @click="handleSearch">查询</el-button>
              <el-button :icon="Refresh" @click="handleReset">重置</el-button>
              <el-tag v-if="selectedModelName" closable type="primary" class="ml-auto" @close="clearSelectedModel">
                当前业务：{{ selectedModelName }}
              </el-tag>
            </div>

            <div class="table-wrap">
              <el-table
                v-loading="tableLoading"
                :data="tableData"
                border
                stripe
                height="100%"
                class="cursor-pointer"
                @row-click="openDetailModal"
              >
                <el-table-column prop="processName" label="流程业务名称" min-width="180" show-overflow-tooltip>
                  <template #default="{ row }">
                    <span class="font-medium text-indigo-600 hover:underline">{{ row.processName }}</span>
                  </template>
                </el-table-column>
                <el-table-column prop="instanceId" label="流程编号" min-width="175" show-overflow-tooltip />
                <el-table-column label="当前节点 / 审批方式" min-width="150" show-overflow-tooltip>
                  <template #default="{ row }">
                    <span>{{ row.currentNodeName === 'complete' ? '已完结' : (row.currentNodeName || row.taskName || '-') }}</span>
                    <el-tag v-if="row.performType === 2" size="small" type="info" class="ml-1">会签</el-tag>
                    <el-tag v-else-if="row.performType === 3" size="small" type="info" class="ml-1">或签</el-tag>
                    <el-tag v-else-if="row.performType === 4" size="small" type="info" class="ml-1">票签</el-tag>
                  </template>
                </el-table-column>
                <el-table-column label="流程状态" width="110" align="center">
                  <template #default="{ row }">
                    <el-tag :type="getStateTagType(row.instanceState)" size="small">
                      {{ getStateLabel(row.instanceState) }}
                    </el-tag>
                  </template>
                </el-table-column>
                <el-table-column label="发起人" min-width="120" show-overflow-tooltip>
                  <template #default="{ row }">
                    <div class="flex items-center gap-1.5">
                      <FlowNodeAvatar v-if="row.createBy" :name="row.createBy" />
                      <span v-else>-</span>
                    </div>
                  </template>
                </el-table-column>
                <el-table-column prop="createTime" label="发起时间" min-width="165" show-overflow-tooltip />
                <el-table-column prop="endTime" label="结束时间" min-width="165" show-overflow-tooltip>
                  <template #default="{ row }">{{ row.endTime || '-' }}</template>
                </el-table-column>
                <el-table-column label="处理耗时" min-width="120" show-overflow-tooltip>
                  <template #default="{ row }">{{ row.duration ? formatDuration(row.duration) : '-' }}</template>
                </el-table-column>
                <el-table-column label="操作" width="100" align="center">
                  <template #default="{ row }">
                    <el-button link type="primary" @click.stop="openDetailModal(row)">查看详情</el-button>
                  </template>
                </el-table-column>
              </el-table>
            </div>

            <div class="pagination-bar">
              <el-pagination
                v-model:current-page="pagination.page"
                v-model:page-size="pagination.pageSize"
                :total="pagination.total"
                :page-sizes="[10, 20, 50]"
                layout="total, sizes, prev, pager, next"
                background
                @current-change="loadTabTable"
                @size-change="handleSearch"
              />
            </div>
          </template>

          <!-- 草稿箱视图 -->
          <div v-else class="drafts-panel">
            <el-table v-loading="draftLoading" :data="filteredDraftList" border stripe height="100%" style="width: 100%">
              <el-table-column prop="processName" label="流程业务名称" min-width="180" />
              <el-table-column prop="instanceId" label="草稿编号" min-width="180" />
              <el-table-column prop="createTime" label="暂存时间" min-width="170" />
              <el-table-column label="操作" width="160" align="center">
                <template #default="{ row }">
                  <el-button link type="primary" @click="resumeDraft(row)">继续编辑</el-button>
                  <el-button link type="danger" @click="removeDraft(row)">删除</el-button>
                </template>
              </el-table-column>
            </el-table>
          </div>
        </div>
      </main>
    </div>

    <!-- 流程详情弹窗（默认占比 80%，支持放大缩小） -->
    <el-drawer
      v-model="detailVisible"
      :size="detailFullscreen ? '100%' : '80%'"
      append-to-body
      destroy-on-close
      class="center-detail-drawer"
    >
      <template #header>
        <div class="flex items-center justify-between pr-2">
          <span class="text-base font-semibold text-slate-800">
            流程详情{{ detailRow.processName ? `：${detailRow.processName}` : '' }}
          </span>
          <WindowZoomToggle v-model="detailFullscreen" />
        </div>
      </template>
      <ApprovalDetailItem
        v-if="detailVisible && detailRow.instanceId"
        :current-task-type="activeTab"
        :instance-id="String(detailRow.instanceId)"
        :task-id="String(detailRow.taskId || '')"
        :instance-state="String(detailRow.instanceState ?? '')"
      />
    </el-drawer>

    <!-- 发起流程 / 草稿箱恢复编辑（默认占比 80%，支持放大缩小） -->
    <ItemDrawer v-if="drawerVisible" v-model="drawerVisible" :record="currentRecord" @update="onDrawerUpdated" />
  </div>
</template>

<script setup lang="ts">
  import { computed, onMounted, reactive, ref, watch } from 'vue';
  import { useRoute } from 'vue-router';
  import { ArrowRight, Bell, CircleCheck, DArrowLeft, DArrowRight, Document, Message, Plus, Promotion, Refresh, Search, Tickets } from '@element-plus/icons-vue';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import ApprovalDetailItem from '../components/approvalDetailItem.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import ItemDrawer from '../launch/ItemDrawer.vue';
  import bpmProcessApi from '@/api/bpm/process';
  import {
    countTaskApi,
    processTaskPagePendingApprovalApi,
    processTaskPageMyApplicationApi,
    processTaskPageMyReceivedApi,
    processTaskPageApprovedApi,
  } from '@/api/bpm/processTask';
  import { processInstanceRemoveApi } from '@/api/bpm/processInstance';
  import { flowIconPrefix } from '@/utils/index';

  const VALID_TABS = ['pendingApproval', 'myApplication', 'myReceived', 'approved', 'draft', 'launch'];

  const INSTANCE_STATE_OPTIONS = [
    { value: 0, label: '审批中', tagType: '' },
    { value: 1, label: '审批通过', tagType: 'success' },
    { value: 2, label: '审批拒绝', tagType: 'danger' },
    { value: 3, label: '撤销审批', tagType: 'warning' },
    { value: 4, label: '超时结束', tagType: 'danger' },
    { value: 5, label: '强制终止', tagType: 'danger' },
    { value: 6, label: '自动通过', tagType: 'success' },
    { value: 7, label: '自动拒绝', tagType: 'danger' },
    { value: -1, label: '暂存待审', tagType: 'info' },
  ];

  const getStateLabel = (state: number) => INSTANCE_STATE_OPTIONS.find((x) => x.value === state)?.label || '-';
  const getStateTagType = (state: number): any => INSTANCE_STATE_OPTIONS.find((x) => x.value === state)?.tagType || 'info';

  const formatDuration = (ms: number) => {
    const totalSec = Math.floor(Number(ms) / 1000);
    if (!totalSec || totalSec < 0) return '-';
    const d = Math.floor(totalSec / 86400);
    const h = Math.floor((totalSec % 86400) / 3600);
    const m = Math.floor((totalSec % 3600) / 60);
    const s = totalSec % 60;
    if (d > 0) return `${d}天${h}时`;
    if (h > 0) return `${h}时${m}分`;
    if (m > 0) return `${m}分${s}秒`;
    return `${s}秒`;
  };

  const route = useRoute();
  const activeTab = ref<string>('launch');
  const sidebarCollapsed = ref(false);
  const keyword = ref('');
  const selectedModelName = ref('');
  const initiatedLoading = ref(false);
  const initiatedModels = ref<any[]>([]);
  const pendingCount = ref(0);
  const tabCounts = reactive({
    myApplication: 0,
    myReceived: 0,
    approved: 0,
  });

  // 发起流程 Tab 状态
  const launchLoading = ref(false);
  const launchKeyword = ref('');
  const selectedLaunchCategory = ref('ALL');
  const launchCategories = ref<any[]>([]);

  const totalLaunchCount = computed(() =>
    launchCategories.value.reduce((sum, cat) => sum + (cat.processList?.length || 0), 0)
  );

  const filteredLaunchCategories = computed(() => {
    const kw = launchKeyword.value.trim().toLowerCase();
    return launchCategories.value
      .filter((cat) => selectedLaunchCategory.value === 'ALL' || cat.categoryName === selectedLaunchCategory.value)
      .map((cat) => {
        const catMatch = String(cat.categoryName || '').toLowerCase().includes(kw);
        const list = (cat.processList || []).filter((p: any) => {
          if (!kw || catMatch) return true;
          return (
            String(p.processName || '').toLowerCase().includes(kw) ||
            String(p.remark || '').toLowerCase().includes(kw)
          );
        });
        return { ...cat, processList: list };
      })
      .filter((cat) => cat.processList.length > 0);
  });

  const filterForm = reactive({
    processName: '',
    createBy: '',
    instanceState: undefined as number | undefined,
  });
  const pagination = reactive({
    page: 1,
    pageSize: 10,
    total: 0,
  });
  const tableLoading = ref(false);
  const tableData = ref<any[]>([]);

  const draftList = ref<any[]>([]);
  const draftLoading = ref(false);
  const drawerVisible = ref(false);
  const currentRecord = ref<any>({});

  const detailVisible = ref(false);
  const detailFullscreen = ref(false);
  const detailRow = ref<any>({});

  const syncTabFromRoute = () => {
    const qTab = String(route.query.tab || '');
    if (VALID_TABS.includes(qTab)) {
      activeTab.value = qTab;
    }
  };

  watch(
    () => route.query.tab,
    () => {
      syncTabFromRoute();
    },
    { immediate: true }
  );

  const loadLaunchList = async () => {
    launchLoading.value = true;
    try {
      const res: any = await bpmProcessApi.launchProcessListApi();
      launchCategories.value = res || [];
    } catch {
      launchCategories.value = [];
    } finally {
      launchLoading.value = false;
    }
  };

  const loadTabTable = async () => {
    if (activeTab.value === 'launch') {
      return loadLaunchList();
    }
    if (activeTab.value === 'draft') {
      return loadDrafts();
    }
    tableLoading.value = true;
    try {
      const params = {
        page: pagination.page,
        pageSize: pagination.pageSize,
        data: {
          processName: filterForm.processName || undefined,
          createBy: activeTab.value !== 'myApplication' ? (filterForm.createBy || undefined) : undefined,
          instanceState: filterForm.instanceState,
        },
      };
      let res: any = {};
      if (activeTab.value === 'pendingApproval') {
        res = await processTaskPagePendingApprovalApi(params);
      } else if (activeTab.value === 'myApplication') {
        res = await processTaskPageMyApplicationApi(params);
      } else if (activeTab.value === 'myReceived') {
        res = await processTaskPageMyReceivedApi(params);
      } else if (activeTab.value === 'approved') {
        res = await processTaskPageApprovedApi(params);
      }
      tableData.value = res?.records || res?.list || [];
      pagination.total = Number(res?.total || tableData.value.length || 0);
    } catch {
      tableData.value = [];
      pagination.total = 0;
    } finally {
      tableLoading.value = false;
    }
  };

  const handleSearch = () => {
    pagination.page = 1;
    loadTabTable();
  };

  const handleReset = () => {
    selectedModelName.value = '';
    filterForm.processName = '';
    filterForm.createBy = '';
    filterForm.instanceState = undefined;
    handleSearch();
  };

  const handleTabChange = (tabName: string) => {
    window.history.replaceState(window.history.state, '', `/bpm/center?tab=${tabName}`);
    pagination.page = 1;
    loadTabTable();
  };

  const switchToLaunch = () => {
    activeTab.value = 'launch';
    handleTabChange('launch');
  };

  const openLaunchDrawer = (proc: any) => {
    currentRecord.value = proc;
    drawerVisible.value = true;
  };

  const loadInitiatedModels = async () => {
    initiatedLoading.value = true;
    try {
      const res = await processTaskPageMyApplicationApi({
        page: 1,
        pageSize: 100,
        data: {},
      });
      const records = res?.records || res?.list || [];
      const map = new Map<string, any>();
      records.forEach((r: any) => {
        const key = r.processId || r.processName;
        if (!key) return;
        if (!map.has(key)) {
          map.set(key, {
            processId: r.processId,
            processName: r.processName || `流程 #${r.processId}`,
            processIcon: r.processIcon,
            count: 1,
          });
        } else {
          map.get(key).count += 1;
        }
      });
      initiatedModels.value = Array.from(map.values());
    } catch {
      initiatedModels.value = [];
    } finally {
      initiatedLoading.value = false;
    }
  };

  const loadPendingCount = async () => {
    try {
      const res = await countTaskApi();
      pendingCount.value = Number(res || 0);
    } catch {
      pendingCount.value = 0;
    }
  };

  const loadTabCounts = async () => {
    const queryCount = async (fn: any) => {
      try {
        const res = await fn({ page: 1, pageSize: 1, data: {} });
        return Number(res?.total ?? res?.records?.length ?? 0);
      } catch {
        return 0;
      }
    };
    const [myApp, myRec, app] = await Promise.all([
      queryCount(processTaskPageMyApplicationApi),
      queryCount(processTaskPageMyReceivedApi),
      queryCount(processTaskPageApprovedApi),
    ]);
    tabCounts.myApplication = myApp;
    tabCounts.myReceived = myRec;
    tabCounts.approved = app;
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
    } catch {
      draftList.value = [];
    } finally {
      draftLoading.value = false;
    }
  };

  const filteredModels = computed(() => {
    const kw = keyword.value.trim().toLowerCase();
    return initiatedModels.value.filter((m) => !kw || (m.processName || '').toLowerCase().includes(kw));
  });

  const filteredDraftList = computed(() => {
    if (!selectedModelName.value) return draftList.value;
    return draftList.value.filter((d) => d.processName === selectedModelName.value);
  });

  const toggleInitiatedModel = (processName: string) => {
    if (selectedModelName.value === processName) {
      clearSelectedModel();
      return;
    }
    selectedModelName.value = processName;
    filterForm.processName = processName;
    if (activeTab.value !== 'myApplication' && activeTab.value !== 'draft') {
      activeTab.value = 'myApplication';
      window.history.replaceState(window.history.state, '', '/bpm/center?tab=myApplication');
    }
    handleSearch();
  };

  const clearSelectedModel = () => {
    selectedModelName.value = '';
    filterForm.processName = '';
    handleSearch();
  };

  const openDetailModal = (row: any) => {
    detailRow.value = row;
    detailVisible.value = true;
  };

  const resumeDraft = (row: any) => {
    currentRecord.value = {
      processId: row.processId,
      processName: row.processName,
      instanceId: row.instanceId,
    };
    drawerVisible.value = true;
  };

  const removeDraft = async (row: any) => {
    await ElMessageBox.confirm(`确认删除草稿「${row.processName}」？`, '提示', { type: 'warning' });
    await processInstanceRemoveApi(row.instanceId);
    ElMessage.success('草稿已删除');
    loadDrafts();
  };

  const onDrawerUpdated = () => {
    loadPendingCount();
    loadTabCounts();
    loadInitiatedModels();
    loadDrafts();
    if (activeTab.value !== 'launch') {
      loadTabTable();
    }
  };

  onMounted(() => {
    syncTabFromRoute();
    loadInitiatedModels();
    loadPendingCount();
    loadTabCounts();
    loadDrafts();
    loadLaunchList();
    if (activeTab.value !== 'launch') {
      loadTabTable();
    }
  });
</script>

<style scoped lang="scss">
  .process-center-page {
    display: flex;
    flex-direction: column;
    height: calc(100vh - 110px);
    min-height: 540px;
    gap: 12px;
    padding: 12px;
    background: var(--el-bg-color-page);
  }

  .center-top-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    padding: 4px 18px 0;
    background: var(--el-bg-color);
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    box-shadow: 0 1px 3px rgb(15 23 42 / 4%);
    flex-shrink: 0;

    &__right {
      display: flex;
      align-items: center;
      padding-bottom: 4px;
      flex-shrink: 0;
    }
  }

  .center-tabs {
    flex: 1;
    min-width: 0;

    :deep(.el-tabs__header) {
      margin-bottom: 0;
    }
    :deep(.el-tabs__nav-wrap::after) {
      display: none;
    }
    :deep(.el-tabs__nav-scroll) {
      overflow-x: auto;
      scrollbar-width: none;
    }
  }

  .tab-label-wrap {
    display: inline-flex;
    align-items: center;
    gap: 6px;
  }

  .tab-icon {
    font-size: 14px;

    &--indigo { color: #4f46e5; }
    &--rose { color: #e11d48; }
    &--blue { color: #2563eb; }
    &--violet { color: #7c3aed; }
    &--emerald { color: #059669; }
    &--amber { color: #d97706; }
  }

  .tab-pill {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    min-width: 20px;
    height: 18px;
    padding: 0 6px;
    border-radius: 999px;
    font-size: 11px;
    font-weight: 600;
    line-height: 1;

    &--indigo { background: #eef2ff; color: #4338ca; }
    &--danger { background: #ffe4e6; color: #e11d48; }
    &--blue { background: #dbeafe; color: #1d4ed8; }
    &--violet { background: #ede9fe; color: #6d28d9; }
    &--emerald { background: #d1fae5; color: #047857; }
    &--amber { background: #fef3c7; color: #b45309; }
    &--muted { background: #f1f5f9; color: #64748b; }
  }

  .quick-launch-btn {
    border-radius: 8px;
    font-weight: 500;
  }

  .launch-total-pill {
    display: inline-flex;
    align-items: center;
    padding: 4px 10px;
    border-radius: 999px;
    font-size: 12px;
    color: #64748b;
    background: #f1f5f9;
  }

  /* 发起流程全宽工作台 */
  .launch-workspace {
    flex: 1;
    min-height: 0;
    display: flex;
    flex-direction: column;
    background: var(--el-bg-color);
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    box-shadow: 0 1px 3px rgb(15 23 42 / 4%);
    overflow: hidden;
  }

  .launch-toolbar {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 12px;
    padding: 14px 18px;
    border-bottom: 1px solid #f1f4f9;

    &__search {
      width: 260px;
      flex-shrink: 0;
    }

    &__pills {
      display: flex;
      align-items: center;
      flex-wrap: wrap;
      gap: 8px;
    }

    &__tip {
      margin-left: auto;
      font-size: 12px;
      color: #94a3b8;
    }
  }

  .category-pill {
    padding: 5px 13px;
    border: 1px solid #e2e8f0;
    border-radius: 999px;
    background: #f8fafc;
    color: #475569;
    font-size: 12.5px;
    font-weight: 500;
    cursor: pointer;
    transition: all 150ms ease;

    &:hover:not(.is-active) {
      border-color: #cbd5e1;
      color: #0f172a;
    }

    &.is-active {
      border-color: var(--el-color-primary);
      background: var(--el-color-primary);
      color: #fff;
    }
  }

  .launch-scroll {
    flex: 1;
    min-height: 0;
    padding: 18px;
  }

  .category-sections {
    display: flex;
    flex-direction: column;
    gap: 22px;
  }

  .category-section {
    &__header {
      display: flex;
      align-items: center;
      gap: 8px;
      margin-bottom: 12px;
    }

    &__title {
      font-size: 14.5px;
      font-weight: 600;
      color: #0f172a;
    }

    &__count {
      padding: 1px 8px;
      border-radius: 999px;
      font-size: 11.5px;
      font-weight: 500;
      color: #64748b;
      background: #f1f5f9;
    }
  }

  .launch-card-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
    gap: 14px;
  }

  .launch-process-card {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 15px 16px;
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    background: #fff;
    cursor: pointer;
    transition: border-color 180ms ease, box-shadow 180ms ease, transform 180ms ease;

    &:hover {
      border-color: #c7d2fe;
      box-shadow: 0 8px 20px rgb(79 70 229 / 8%);
      transform: translateY(-2px);

      .launch-process-card__cta {
        color: var(--el-color-primary);
        opacity: 1;
        transform: translateX(0);
      }
    }

    &__icon {
      display: flex;
      align-items: center;
      justify-content: center;
      width: 42px;
      height: 42px;
      border-radius: 10px;
      background: #eef2ff;
      color: #4f46e5;
      font-size: 21px;
      flex-shrink: 0;
    }

    &__body {
      flex: 1;
      min-width: 0;
    }

    &__title {
      font-size: 14px;
      font-weight: 600;
      color: #0f172a;
      line-height: 20px;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__desc {
      margin-top: 3px;
      font-size: 12px;
      color: #64748b;
      line-height: 17px;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    &__cta {
      display: inline-flex;
      align-items: center;
      gap: 2px;
      font-size: 12px;
      font-weight: 500;
      color: #94a3b8;
      opacity: 0.65;
      transform: translateX(-2px);
      transition: all 180ms ease;
      flex-shrink: 0;
    }
  }

  /* 办理列表两栏工作台 */
  .center-workspace {
    flex: 1;
    min-height: 0;
    display: flex;
    gap: 12px;
  }

  .process-center-sidebar {
    width: 236px;
    flex-shrink: 0;
    display: flex;
    flex-direction: column;
    background: var(--el-bg-color);
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    transition: width 0.2s ease;
    overflow: hidden;

    &.is-collapsed {
      width: 48px;
      .sidebar-header {
        justify-content: center;
        padding: 12px 0;
      }
    }
  }

  .sidebar-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 12px 14px;
    border-bottom: 1px solid #f1f4f9;
  }

  .sidebar-title {
    font-size: 14px;
    font-weight: 600;
    color: var(--el-text-color-primary);
  }

  .sidebar-search {
    padding: 10px 12px;
  }

  .sidebar-list {
    flex: 1;
    min-height: 0;
  }

  .launch-item {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 9px 10px;
    border-radius: 8px;
    border: 1px solid #f1f4f9;
    cursor: pointer;
    transition: all 0.18s ease;

    &:hover,
    &.is-active {
      border-color: var(--el-color-primary-light-5);
      background: var(--el-color-primary-light-9);
    }

    &__icon {
      width: 32px;
      height: 32px;
      flex-shrink: 0;
      display: flex;
      align-items: center;
      justify-content: center;
      border-radius: 8px;
      background: #eef2ff;
      color: #4f46e5;
      font-size: 18px;
    }
  }

  .sidebar-footer {
    padding: 10px 12px;
    border-top: 1px solid #f1f4f9;
    text-align: center;
  }

  .process-center-main {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    background: var(--el-bg-color);
    border: 1px solid #e8ecf4;
    border-radius: 12px;
    overflow: hidden;
  }

  .center-body {
    flex: 1;
    min-height: 0;
    display: flex;
    flex-direction: column;
    padding: 14px 16px;
    gap: 12px;
  }

  .toolbar-row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 10px;
    flex-shrink: 0;
  }

  .table-wrap {
    flex: 1;
    min-height: 0;
    width: 100%;
  }

  .pagination-bar {
    display: flex;
    justify-content: flex-end;
    flex-shrink: 0;
  }

  .drafts-panel {
    flex: 1;
    min-height: 0;
    width: 100%;
  }

  :deep(.center-detail-drawer .el-drawer__body) {
    padding: 0 16px 16px;
    display: flex;
    flex-direction: column;
  }
</style>
