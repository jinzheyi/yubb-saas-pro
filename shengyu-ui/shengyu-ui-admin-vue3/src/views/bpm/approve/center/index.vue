<template>
  <div class="process-center-page">
    <!-- 顶部全宽统一导航栏（发起流程置顶，所有 Tab 配备精美图标与实时徽标） -->
    <header class="center-top-header">
      <el-tabs v-model="activeTab" class="center-tabs" @tab-change="handleTabChange">
        <el-tab-pane name="launch">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--indigo"><Promotion /></el-icon>
              <span>{{ $t('bpm.k0284') }}</span>
              <span class="tab-pill tab-pill--indigo">{{ totalLaunchCount }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="pendingApproval">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--rose"><Bell /></el-icon>
              <span>{{ $t('bpm.k0612') }}</span>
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
              <span>{{ $t('bpm.k0619') }}</span>
              <span class="tab-pill tab-pill--blue">{{ tabCounts.myApplication }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="myReceived">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--violet"><Message /></el-icon>
              <span>{{ $t('bpm.k0660') }}</span>
              <span class="tab-pill tab-pill--violet">{{ tabCounts.myReceived }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="approved">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--emerald"><CircleCheck /></el-icon>
              <span>{{ $t('bpm.k0622') }}</span>
              <span class="tab-pill tab-pill--emerald">{{ tabCounts.approved }}</span>
            </span>
          </template>
        </el-tab-pane>
        <el-tab-pane name="draft">
          <template #label>
            <span class="tab-label-wrap">
              <el-icon class="tab-icon tab-icon--amber"><Document /></el-icon>
              <span>{{ $t('bpm.k1114') }}</span>
              <span :class="['tab-pill', draftList.length > 0 ? 'tab-pill--amber' : 'tab-pill--muted']">
                {{ draftList.length }}
              </span>
            </span>
          </template>
        </el-tab-pane>
      </el-tabs>

      <div class="center-top-header__right">
        <el-button
          size="small"
          plain
          @click="signatureModalRef?.open()"
        >
          我的电子签章
        </el-button>
        <el-button
          size="small"
          plain
          @click="openProxyDrawer"
        >
          {{ $t('ui.delegationSettings') }}
        </el-button>
        <el-button
          v-if="activeTab !== 'launch'"
          type="primary"
          size="small"
          :icon="Plus"
          class="quick-launch-btn"
          @click="switchToLaunch"
        >
          {{ $t('ui.startProcess') }}
        </el-button>
        <span v-else class="launch-total-pill">
          {{ $t('bpm.availableProcessesPill', { count: totalLaunchCount }) }}
        </span>
      </div>
    </header>

    <!-- 发起流程 Tab：全宽纯净发起目录（不展示左侧我发起过的流程） -->
    <section v-if="activeTab === 'launch'" v-loading="launchLoading" class="launch-workspace">
      <div class="launch-toolbar">
        <el-input
          v-model="launchKeyword"
          class="launch-toolbar__search"
          :placeholder="$t('bpm.k0707')"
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
            {{ $t('bpm.allCount', { count: totalLaunchCount }) }}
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
        <span class="launch-toolbar__tip">{{ $t('bpm.k0951') }}</span>
      </div>

      <el-scrollbar class="launch-scroll">
        <el-empty v-if="!launchLoading && !filteredLaunchCategories.length" :description="$t('bpm.k0783')" :image-size="88" />
        <div v-else class="category-sections">
          <section
            v-if="quickLaunchProcesses.length && !launchKeyword && selectedLaunchCategory === 'ALL'"
            class="category-section quick-launch-section"
          >
            <div class="category-section__header">
              <span class="category-section__title">{{ $t('bpm.k0534') }}</span>
              <span class="category-section__count">{{ $t('bpm.itemsCount', { count: quickLaunchProcesses.length }) }}</span>
            </div>
            <div class="launch-card-grid">
              <div
                v-for="proc in quickLaunchProcesses"
                :key="'quick_' + proc.processId"
                class="launch-process-card"
                @click="openLaunchDrawer(proc)"
              >
                <div class="launch-process-card__icon">
                  <LeIcon :icon-class="`${flowIconPrefix}${proc.processIcon || 'approval'}`" />
                </div>
                <div class="launch-process-card__body">
                  <div class="launch-process-card__title" :title="proc.processName">{{ proc.processName }}</div>
                  <div class="launch-process-card__desc" :title="proc.remark || $t('bpm.k0952')">
                    {{ proc.remark || $t('bpm.k0952') }}
                  </div>
                </div>
                <button
                  type="button"
                  class="launch-fav-btn"
                  :class="{ 'is-active': isFavorite(proc.processId) }"
                  :title="$t('ui.toggleFavorite')"
                  @click.stop="toggleFavorite(proc.processId)"
                >
                  <el-icon><StarFilled v-if="isFavorite(proc.processId)" /><Star v-else /></el-icon>
                </button>
                <div class="launch-process-card__cta">
                  <span>{{ $t('bpm.k0269') }}</span>
                  <el-icon><ArrowRight /></el-icon>
                </div>
              </div>
            </div>
          </section>
          <section v-for="cat in filteredLaunchCategories" :key="cat.categoryId" class="category-section">
            <div class="category-section__header">
              <span class="category-section__title">{{ cat.categoryName }}</span>
              <span class="category-section__count">{{ $t('bpm.itemsCount', { count: (cat.processList || []).length }) }}</span>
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
                  <div class="launch-process-card__desc" :title="proc.remark || $t('bpm.k0952')">
                    {{ proc.remark || $t('bpm.k0952') }}
                  </div>
                </div>
                <button
                  type="button"
                  class="launch-fav-btn"
                  :class="{ 'is-active': isFavorite(proc.processId) }"
                  :title="$t('ui.toggleFavorite')"
                  @click.stop="toggleFavorite(proc.processId)"
                >
                  <el-icon><StarFilled v-if="isFavorite(proc.processId)" /><Star v-else /></el-icon>
                </button>
                <div class="launch-process-card__cta">
                  <span>{{ $t('bpm.k0269') }}</span>
                  <el-icon><ArrowRight /></el-icon>
                </div>
              </div>
            </div>
          </section>
        </div>
      </el-scrollbar>
    </section>

    <!-- 办理列表 Tabs：左侧对应Tab业务列表 + 右侧全宽业务数据表格 -->
    <div v-else class="center-workspace">
      <aside :class="['process-center-sidebar', { 'is-collapsed': sidebarCollapsed }]">
        <div class="sidebar-header">
          <span v-if="!sidebarCollapsed" class="sidebar-title">{{ sidebarMeta.title }}</span>
          <el-tooltip :content="sidebarCollapsed ? $t('bpm.k0498') : $t('bpm.k0736')" placement="right">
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
            <el-input v-model="keyword" :placeholder="sidebarMeta.searchPlaceholder" clearable size="small" :prefix-icon="Search" />
          </div>

          <el-scrollbar class="sidebar-list">
            <div v-loading="sidebarLoading" class="px-2 pb-3">
              <el-empty v-if="!filteredSidebarTree.length" :description="sidebarMeta.emptyText" :image-size="56" />

              <el-tree
                v-else
                :data="filteredSidebarTree"
                node-key="nodeKey"
                default-expand-all
                :expand-on-click-node="false"
                class="sidebar-model-tree"
              >
                <template #default="{ data }">
                  <!-- 分类层级节点 -->
                  <div v-if="data.isCategory" class="tree-category-node">
                    <el-icon class="text-amber-500 shrink-0"><FolderOpened /></el-icon>
                    <span class="truncate font-medium text-slate-700">{{ data.label }}</span>
                    <span class="ml-auto text-[11px] text-slate-400 shrink-0">({{ data.totalCount }})</span>
                  </div>
                  <!-- 流程模型节点 -->
                  <div
                    v-else
                    :class="['tree-model-node', { 'is-active': selectedModelKey === data.processKey }]"
                    @click.stop="toggleSidebarModel(data)"
                  >
                    <div class="launch-item__icon shrink-0">
                      <LeIcon :icon-class="`${flowIconPrefix}${data.processIcon || 'approval'}`" />
                    </div>
                    <div class="min-w-0 flex-1">
                      <div class="truncate text-[13px] font-medium text-slate-700" :title="data.label">{{ data.label }}</div>
                      <div class="truncate text-[11px] text-slate-400">{{ sidebarMeta.countPrefix }} {{ data.count }} {{ sidebarMeta.countUnit }}</div>
                    </div>
                  </div>
                </template>
              </el-tree>
            </div>
          </el-scrollbar>

          <div class="sidebar-footer">
            <el-button link type="primary" size="small" @click="switchToLaunch">{{ $t('bpm.k0264') }}</el-button>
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
                :placeholder="$t('ui.processBizName')"
                clearable
                style="width: 200px"
                @keyup.enter="handleSearch"
              />
              <el-input
                v-if="activeTab !== 'myApplication'"
                v-model="filterForm.createBy"
                :placeholder="$t('ui.initiator')"
                clearable
                style="width: 150px"
                @keyup.enter="handleSearch"
              />
              <el-select v-model="filterForm.instanceState" :placeholder="$t('ui.processStatusBpm')" clearable style="width: 130px" @change="handleSearch">
                <el-option v-for="op in INSTANCE_STATE_OPTIONS" :key="op.value" :label="op.label" :value="op.value" />
              </el-select>
              <el-select
                v-model="filterForm.processCategoryId"
                :placeholder="$t('bpm.k0882')"
                clearable
                filterable
                style="width: 150px"
                @change="handleSearch"
              >
                <el-option
                  v-for="cat in categoryFilterOptions"
                  :key="cat.value"
                  :label="cat.label"
                  :value="cat.value"
                />
              </el-select>
              <el-date-picker
                v-model="filterForm.timeRange"
                type="datetimerange"
                range-separator="至"
                :start-placeholder="$t('bpm.k0282')"
                :end-placeholder="$t('bpm.k0289')"
                value-format="YYYY-MM-DD HH:mm:ss"
                style="width: 340px"
                @change="handleSearch"
              />
              <el-checkbox v-model="filterForm.timeout" @change="handleSearch">{{ $t('bpm.k0102') }}</el-checkbox>
              <el-button type="primary" :icon="Search" @click="handleSearch">{{ $t('ui.query') }}</el-button>
              <el-button :icon="Refresh" @click="handleReset">{{ $t('ui.reset') }}</el-button>
              <template v-if="activeTab === 'pendingApproval' && selectedPendingRows.length > 0">
                <el-divider direction="vertical" />
                <span class="text-[13px] text-slate-600">已选 {{ selectedPendingRows.length }} 项</span>
                <el-button type="success" size="small" :loading="batchSubmitting" @click="handleBatchExecute('agree')">{{ $t('ui.batchApprove') }}</el-button>
                <el-button type="danger" plain size="small" :loading="batchSubmitting" @click="handleBatchExecute('reject')">{{ $t('ui.batchReject') }}</el-button>
              </template>
              <el-tag v-if="selectedModelName" closable type="primary" class="ml-auto" @close="clearSelectedModel">
                当前模型：{{ selectedModelName }}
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
                @selection-change="handleSelectionChange"
              >
                <el-table-column v-if="activeTab === 'pendingApproval'" type="selection" width="46" />
                <el-table-column prop="processName" :label="$t('ui.processBizName')" min-width="200" show-overflow-tooltip>
                  <template #default="{ row }">
                    <span class="font-medium text-indigo-600 hover:underline">{{ row.title || row.processName }}</span>
                    <el-tag v-if="row.urgent" size="small" type="danger" effect="dark" class="ml-1">{{ $t('ui.urgent') }}</el-tag>
                    <span
                      v-if="row.title && row.processName && row.title !== row.processName"
                      class="ml-1 text-[12px] text-slate-400"
                    >
                      （{{ row.processName }}）
                    </span>
                  </template>
                </el-table-column>
                <el-table-column prop="processModeName" :label="$t('ui.processModel')" min-width="170" show-overflow-tooltip>
                  <template #default="{ row }">
                    <el-tag v-if="row.processModeName" size="small" effect="plain" type="info">{{ row.processModeName }}</el-tag>
                    <span v-else class="text-slate-400">-</span>
                  </template>
                </el-table-column>
                <el-table-column prop="instanceId" :label="$t('bpm.k0911')" min-width="180" show-overflow-tooltip />
                <el-table-column :label="$t('bpm.k0598')" min-width="180" show-overflow-tooltip>
                  <template #default="{ row }">
                    <span>{{ row.currentNodeName === 'complete' ? '已完结' : (row.currentNodeName || row.taskName || '-') }}</span>
                    <el-tag v-if="row.performType === 2" size="small" type="info" class="ml-1">{{ $t('ui.countersign') }}</el-tag>
                    <el-tag v-else-if="row.performType === 3" size="small" type="info" class="ml-1">{{ $t('bpm.k0629') }}</el-tag>
                    <el-tag v-else-if="row.performType === 4" size="small" type="info" class="ml-1">{{ $t('bpm.k1018') }}</el-tag>
                  </template>
                </el-table-column>
                <el-table-column :label="$t('ui.processStatusBpm')" width="135" align="center">
                  <template #default="{ row }">
                    <el-tag :type="getStateTagType(row.instanceState)" size="small">
                      {{ getStateLabel(row.instanceState) }}
                    </el-tag>
                    <el-tag v-if="isRowTimeout(row)" type="danger" size="small" effect="dark" class="ml-1">{{ $t('bpm.k1314') }}</el-tag>
                  </template>
                </el-table-column>
                <el-table-column :label="$t('ui.initiator')" min-width="120" show-overflow-tooltip>
                  <template #default="{ row }">
                    <div class="flex items-center gap-1.5">
                      <FlowNodeAvatar
                        v-if="row.createBy || row.launchBy || row.creatorName"
                        :name="row.createBy || row.launchBy || row.creatorName"
                      />
                      <span v-else>-</span>
                    </div>
                  </template>
                </el-table-column>
                <el-table-column :label="$t('bpm.k0283')" min-width="165" show-overflow-tooltip>
                  <template #default="{ row }">{{ row.launchTime || row.createTime || '-' }}</template>
                </el-table-column>
                <el-table-column prop="endTime" :label="$t('ui.endTime')" min-width="165" show-overflow-tooltip>
                  <template #default="{ row }">{{ row.endTime || '-' }}</template>
                </el-table-column>
                <el-table-column :label="$t('bpm.k0382')" min-width="110" show-overflow-tooltip>
                  <template #default="{ row }">{{ formatRowDuration(row) }}</template>
                </el-table-column>
                <el-table-column :label="$t('ui.actions')" width="105" align="center" fixed="right">
                  <template #default="{ row }">
                    <el-button link type="primary" class="action-link-btn" @click.stop="openDetailModal(row)">{{ $t('ui.viewDetail') }}</el-button>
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

          <!-- 草稿箱视图（统一顶部搜索栏与筛选标签） -->
          <template v-else>
            <div class="toolbar-row">
              <el-input
                v-model="filterForm.processName"
                :placeholder="$t('ui.processBizName')"
                clearable
                style="width: 220px"
                @keyup.enter="handleSearch"
              />
              <el-button type="primary" :icon="Search" @click="handleSearch">{{ $t('ui.query') }}</el-button>
              <el-button :icon="Refresh" @click="handleReset">{{ $t('ui.reset') }}</el-button>
              <el-tag v-if="selectedModelName" closable type="primary" class="ml-auto" @close="clearSelectedModel">
                当前模型：{{ selectedModelName }}
              </el-tag>
            </div>
            <div class="drafts-panel">
              <el-table v-loading="draftLoading" :data="filteredDraftList" border stripe height="100%" style="width: 100%">
                <el-table-column prop="processName" :label="$t('ui.processBizName')" min-width="180">
                  <template #default="{ row }">
                    <span>{{ row.title || row.processName }}</span>
                    <el-tag v-if="row.urgent" size="small" type="danger" effect="dark" class="ml-1">{{ $t('ui.urgent') }}</el-tag>
                  </template>
                </el-table-column>
                <el-table-column prop="processModeName" :label="$t('ui.processModel')" min-width="160" show-overflow-tooltip>
                  <template #default="{ row }">
                    <el-tag v-if="row.processModeName" size="small" effect="plain" type="info">{{ row.processModeName }}</el-tag>
                    <span v-else class="text-slate-400">-</span>
                  </template>
                </el-table-column>
                <el-table-column prop="instanceId" :label="$t('bpm.k1116')" min-width="180" />
                <el-table-column prop="createTime" :label="$t('bpm.k0782')" min-width="170" />
                <el-table-column :label="$t('ui.actions')" width="150" align="center" fixed="right">
                  <template #default="{ row }">
                    <el-button link type="primary" class="action-link-btn" @click="resumeDraft(row)">{{ $t('bpm.k1065') }}</el-button>
                    <el-button link type="danger" class="action-link-btn" @click="removeDraft(row)">{{ $t('ui.delete') }}</el-button>
                  </template>
                </el-table-column>
              </el-table>
            </div>
          </template>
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
        @success="onDetailSuccess"
        @close="detailVisible = false"
      />
    </el-drawer>

    <!-- 发起流程 / 草稿箱恢复编辑（默认占比 80%，支持放大缩小） -->
    <ItemDrawer v-if="drawerVisible" v-model="drawerVisible" :record="currentRecord" @update="onDrawerUpdated" />

    <!-- 个人代理设置抽屉 -->
    <el-drawer v-model="proxyDrawerVisible" :title="$t('bpm.k0626')" size="460px" destroy-on-close>
      <el-alert
        type="info"
        :closable="false"
        show-icon
        style="margin-bottom: 16px"
        :title="$t('bpm.k0551')"
      />
      <el-form label-position="top" :model="proxyForm" v-loading="proxyLoading">
        <el-form-item :label="$t('bpm.k0113')" required>
          <el-select v-model="proxyForm.transferId" filterable :placeholder="$t('bpm.k1253')" popper-class="proxy-drawer-popper" style="width: 100%">
            <el-option
              v-for="u in proxyUserOptions"
              :key="u.id"
              :label="u.nickname"
              :value="String(u.id)"
            />
          </el-select>
        </el-form-item>
        <el-form-item :label="$t('bpm.k0114')" required>
          <el-date-picker
            v-model="proxyForm.timeRange"
            type="datetimerange"
            range-separator="至"
            :start-placeholder="$t('ui.startTime')"
            :end-placeholder="$t('ui.endTime')"
            value-format="YYYY-MM-DD HH:mm:ss"
            popper-class="proxy-drawer-popper"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item :label="$t('bpm.k0968')">
          <el-select
            v-model="proxyForm.processScopeList"
            multiple
            filterable
            clearable
            collapse-tags
            collapse-tags-tooltip
            popper-class="proxy-drawer-popper"
            :placeholder="$t('bpm.k0981')"
            style="width: 100%"
          >
            <el-option
              v-for="p in proxyProcessOptions"
              :key="p.processKey"
              :label="`${p.processName} (${p.processKey})`"
              :value="p.processKey"
            />
          </el-select>
        </el-form-item>
        <el-form-item :label="$t('ui.enabledStatus')">
          <el-switch v-model="proxyForm.enable" :active-value="1" :inactive-value="0" :active-text="$t('bpm.k0346')" :inactive-text="$t('bpm.k0150')" />
        </el-form-item>
        <el-form-item :label="$t('bpm.k0334')">
          <el-switch v-model="proxyForm.transferExisting" :active-value="1" :inactive-value="0" :active-text="$t('bpm.k0776')" :inactive-text="$t('bpm.k0344')" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="proxyDrawerVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" :loading="proxySaving" @click="saveProxySettings">{{ $t('bpm.k0132') }}</el-button>
      </template>
    </el-drawer>
    <UserSignatureModal ref="signatureModalRef" />
  </div>
</template>

<script setup lang="ts">
  defineOptions({ name: 'BpmCenter' })
  import { computed, onDeactivated, onMounted, reactive, ref, watch } from 'vue';

  // 页面切走/隐藏时关闭全部弹层，防止 keep-alive 缓存下 teleport 残留遮挡新页面
  onDeactivated(() => {
    detailVisible.value = false
    drawerVisible.value = false
    proxyDrawerVisible.value = false
  })

  import { useRoute } from 'vue-router';
  import { ArrowRight, Bell, CircleCheck, DArrowLeft, DArrowRight, Document, FolderOpened, Message, Plus, Promotion, Refresh, Search, Star, StarFilled, Tickets } from '@element-plus/icons-vue';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import ApprovalDetailItem from '../components/approvalDetailItem.vue';
  import UserSignatureModal from '../components/UserSignatureModal.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import ItemDrawer from '../launch/ItemDrawer.vue';
  import { getLaunchOverviewApi, recordLaunchRecentApi, toggleLaunchFavoriteApi } from '@/api/bpm/launchFavorite';
  import bpmProcessApi from '@/api/bpm/process';
  import {
    countTaskApi,
    processTaskPagePendingApprovalApi,
    processTaskPageMyApplicationApi,
    processTaskPageMyReceivedApi,
    processTaskPageApprovedApi,
    batchExecuteTaskApi,
  } from '@/api/bpm/processTask';
  import { processInstanceRemoveApi } from '@/api/bpm/processInstance';
  import { getMyTransfer, saveMyTransfer } from '@/views/bpm/flow/transferConfigure/api';
  import { getSimpleUserList } from '@/api/system/user';
  import { flowIconPrefix } from '@/utils/index';
import { bt } from '@/utils/bpmI18n'

  const proxyDrawerVisible = ref(false);
  const selectedPendingRows = ref<any[]>([]);
  const batchSubmitting = ref(false);

  const handleSelectionChange = (rows: any[]) => {
    selectedPendingRows.value = rows || [];
  };

  const handleBatchExecute = async (action: 'agree' | 'reject') => {
    const taskIds = selectedPendingRows.value.map((r) => r.taskId).filter(Boolean);
    if (!taskIds.length) {
      ElMessage.warning(bt('bpm.k0637'));
      return;
    }
    const label = action === 'agree' ? '批量同意' : '批量拒绝';
    try {
      const { value: opinion } = await ElMessageBox.prompt(
        `已选择 ${taskIds.length} 条待办任务，请输入统一审批意见（含必填子表单的任务将自动跳过）：`,
        label,
        {
          confirmButtonText: `确认${label}`,
          cancelButtonText: bt('bpm.k0293'),
          inputPlaceholder: action === 'agree' ? '同意' : '请填写拒绝原因',
          inputValue: action === 'agree' ? '同意' : '',
        }
      );
      batchSubmitting.value = true;
      const res: any = await batchExecuteTaskApi({ taskIds, action, opinion });
      const successCount = res?.successCount ?? 0;
      const skippedCount = res?.skippedCount ?? 0;
      if (skippedCount > 0 && Array.isArray(res?.skippedDetails)) {
        const detailText = res.skippedDetails
          .map((d: any) => `• ${d.taskName || d.taskId}：${d.reason}`)
          .join('\n');
        await ElMessageBox.alert(
          `成功处理 ${successCount} 条，跳过 ${skippedCount} 条：\n${detailText}`,
          '批量审批结果明细',
          { type: successCount > 0 ? 'warning' : 'info' }
        );
      } else {
        ElMessage.success(`${label}完成：共处理 ${successCount} 条`);
      }
      selectedPendingRows.value = [];
      loadTabTable();
      loadPendingCount();
      loadTabCounts();
      loadSidebarModels();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    } finally {
      batchSubmitting.value = false;
    }
  };
  const proxyLoading = ref(false);
  const proxySaving = ref(false);
  const proxyUserOptions = ref<any[]>([]);
  const proxyProcessOptions = computed(() => {
    const list: Array<{ processKey: string; processName: string }> = [];
    const seen = new Set<string>();
    (launchCategories.value || []).forEach((cat: any) => {
      (cat.processList || []).forEach((p: any) => {
        if (p?.processKey && !seen.has(p.processKey)) {
          seen.add(p.processKey);
          list.push({ processKey: p.processKey, processName: p.processName || p.processKey });
        }
      });
    });
    return list;
  });
  const proxyForm = reactive<{
    transferId: string;
    timeRange: [string, string] | [];
    processScopeList: string[];
    enable: number;
    transferExisting: number;
  }>({
    transferId: '',
    timeRange: [],
    processScopeList: [],
    enable: 1,
    transferExisting: 0,
  });

  const signatureModalRef = ref<any>();
  const openProxyDrawer = async () => {
    proxyDrawerVisible.value = true;
    proxyLoading.value = true;
    try {
      const [users, myCfg] = await Promise.all([
        proxyUserOptions.value.length > 0 ? Promise.resolve(proxyUserOptions.value) : getSimpleUserList(),
        getMyTransfer().catch(() => null),
        launchCategories.value.length > 0 ? Promise.resolve() : loadLaunchList().catch(() => {}),
      ]);
      proxyUserOptions.value = users || [];
      if (myCfg) {
        proxyForm.transferId = myCfg.transferId ? String(myCfg.transferId) : '';
        proxyForm.timeRange = myCfg.beginTime && myCfg.endTime ? [myCfg.beginTime, myCfg.endTime] : [];
        proxyForm.processScopeList = myCfg.processScope
          ? String(myCfg.processScope).split(',').map((s: string) => s.trim()).filter(Boolean)
          : [];
        proxyForm.enable = myCfg.enable ?? 1;
        proxyForm.transferExisting = myCfg.transferExisting ?? 0;
      } else {
        proxyForm.transferId = '';
        proxyForm.timeRange = [];
        proxyForm.processScopeList = [];
        proxyForm.enable = 1;
        proxyForm.transferExisting = 0;
      }
    } finally {
      proxyLoading.value = false;
    }
  };

  const saveProxySettings = async () => {
    if (!proxyForm.transferId) {
      ElMessage.warning(bt('bpm.k1253'));
      return;
    }
    if (!proxyForm.timeRange || proxyForm.timeRange.length !== 2) {
      ElMessage.warning(bt('bpm.k1254'));
      return;
    }
    proxySaving.value = true;
    try {
      await saveMyTransfer({
        transferId: proxyForm.transferId,
        beginTime: proxyForm.timeRange[0],
        endTime: proxyForm.timeRange[1],
        processScope: proxyForm.processScopeList.length > 0 ? proxyForm.processScopeList.join(',') : '',
        enable: proxyForm.enable,
        transferExisting: proxyForm.transferExisting,
      });
      ElMessage.success(bt('bpm.k0085'));
      proxyDrawerVisible.value = false;
    } catch (e) {
      console.error(e);
    } finally {
      proxySaving.value = false;
    }
  };

  const VALID_TABS = ['pendingApproval', 'myApplication', 'myReceived', 'approved', 'draft', 'launch'];

  const INSTANCE_STATE_OPTIONS = [
    { value: 0, label: bt('bpm.k0445'), tagType: '' },
    { value: 1, label: bt('bpm.k0480'), tagType: 'success' },
    { value: 2, label: bt('bpm.k0466'), tagType: 'danger' },
    { value: 3, label: bt('bpm.k0721'), tagType: 'warning' },
    { value: 4, label: bt('bpm.k1317'), tagType: 'danger' },
    { value: 5, label: bt('bpm.k0571'), tagType: 'danger' },
    { value: 6, label: bt('bpm.k1093'), tagType: 'success' },
    { value: 7, label: bt('bpm.k1085'), tagType: 'danger' },
    { value: -1, label: bt('bpm.k0781'), tagType: 'info' },
  ];

  const getStateLabel = (state: number) => INSTANCE_STATE_OPTIONS.find((x) => x.value === state)?.label || '-';
  const getStateTagType = (state: number): any => INSTANCE_STATE_OPTIONS.find((x) => x.value === state)?.tagType || 'info';

  const formatDuration = (ms: number) => {
    const val = Number(ms);
    if (!Number.isFinite(val) || val < 0) return '-';
    if (val < 1000) return `${Math.max(1, Math.round(val))}毫秒`;
    const totalSec = Math.floor(val / 1000);
    const d = Math.floor(totalSec / 86400);
    const h = Math.floor((totalSec % 86400) / 3600);
    const m = Math.floor((totalSec % 3600) / 60);
    const s = totalSec % 60;
    if (d > 0) return `${d}天${h}时`;
    if (h > 0) return `${h}时${m}分`;
    if (m > 0) return `${m}分${s}秒`;
    return `${s}秒`;
  };

  const formatRowDuration = (row: any) => {
    if (row?.duration !== undefined && row?.duration !== null && row?.duration !== '') {
      return formatDuration(row.duration);
    }
    if (row?.createTime && row?.endTime) {
      const diff = new Date(row.endTime).getTime() - new Date(row.createTime).getTime();
      if (diff >= 0) return formatDuration(diff);
    }
    return '-';
  };

  const route = useRoute();
  const activeTab = ref<string>('launch');
  const sidebarCollapsed = ref(false);
  const keyword = ref('');
  const selectedModelId = ref('');
  const selectedModelKey = ref('');
  const selectedModelName = ref('');
  const sidebarLoading = ref(false);
  const categoryTree = ref<any[]>([]);
  const tabModelStats = ref<Map<string, { count: number; processId: string; processName: string; processIcon?: string; processKey: string }>>(new Map());
  const SIDEBAR_META_MAP: Record<string, { title: string; searchPlaceholder: string; emptyText: string; countPrefix: string; countUnit: string }> = {
    pendingApproval: {
      title: bt('bpm.k0610'),
      searchPlaceholder: '搜索待审批的模型或分类...',
      emptyText: bt('bpm.k0794'),
      countPrefix: '待审批',
      countUnit: '项',
    },
    myApplication: {
      title: bt('bpm.k0621'),
      searchPlaceholder: '搜索我发起的模型或分类...',
      emptyText: bt('bpm.k0788'),
      countPrefix: '已发起',
      countUnit: '次',
    },
    myReceived: {
      title: bt('bpm.k0661'),
      searchPlaceholder: '搜索抄送我的模型或分类...',
      emptyText: bt('bpm.k0796'),
      countPrefix: '收到抄送',
      countUnit: '条',
    },
    approved: {
      title: bt('bpm.k0624'),
      searchPlaceholder: '搜索我已审批的模型或分类...',
      emptyText: bt('bpm.k0795'),
      countPrefix: '已审批',
      countUnit: '次',
    },
    draft: {
      title: bt('bpm.k1115'),
      searchPlaceholder: '搜索草稿箱的模型或分类...',
      emptyText: bt('bpm.k0803'),
      countPrefix: '草稿',
      countUnit: '份',
    },
  };
  const sidebarMeta = computed(() => SIDEBAR_META_MAP[activeTab.value] || SIDEBAR_META_MAP.myApplication);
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
  const LAUNCH_FAV_KEY = 'bpm_launch_favorites_v1';
  const LAUNCH_RECENT_KEY = 'bpm_launch_recent_v1';
  const launchFavorites = ref<string[]>([]);
  const launchRecent = ref<string[]>([]);

  function readLaunchIds(key: string): string[] {
    try {
      const raw = localStorage.getItem(key);
      const arr = raw ? JSON.parse(raw) : [];
      return Array.isArray(arr) ? arr.map((v: any) => String(v)) : [];
    } catch (e) {
      return [];
    }
  }

  function writeLaunchIds(key: string, ids: string[]) {
    try {
      localStorage.setItem(key, JSON.stringify(ids));
    } catch (e) {
      // ignore storage quota / privacy mode errors
    }
  }

  // 收藏与最近发起以后端为准，接口异常时回退本地缓存，保证弱网/离线可用
  const loadLaunchOverview = async () => {
    try {
      const res: any = await getLaunchOverviewApi();
      const favs = Array.isArray(res?.favoriteProcessIds) ? res.favoriteProcessIds.map((v: any) => String(v)) : [];
      const recents = Array.isArray(res?.recentProcessIds) ? res.recentProcessIds.map((v: any) => String(v)) : [];
      launchFavorites.value = favs;
      launchRecent.value = recents;
      writeLaunchIds(LAUNCH_FAV_KEY, favs);
      writeLaunchIds(LAUNCH_RECENT_KEY, recents);
    } catch {
      launchFavorites.value = readLaunchIds(LAUNCH_FAV_KEY);
      launchRecent.value = readLaunchIds(LAUNCH_RECENT_KEY);
    }
  };

  const allLaunchProcesses = computed(() => {
    const map = new Map<string, any>();
    (launchCategories.value || []).forEach((cat: any) => {
      (cat.processList || []).forEach((proc: any) => {
        if (proc && proc.processId != null) {
          map.set(String(proc.processId), proc);
        }
      });
    });
    return map;
  });

  const quickLaunchProcesses = computed(() => {
    const ids = [...launchFavorites.value, ...launchRecent.value];
    const seen = new Set<string>();
    const list: any[] = [];
    for (const id of ids) {
      if (seen.has(id)) continue;
      seen.add(id);
      const proc = allLaunchProcesses.value.get(id);
      if (proc) list.push(proc);
      if (list.length >= 8) break;
    }
    return list;
  });

  const isFavorite = (processId: any) => launchFavorites.value.includes(String(processId));

  const toggleFavorite = async (processId: any) => {
    const id = String(processId);
    const idx = launchFavorites.value.indexOf(id);
    const wasFavorite = idx >= 0;
    if (wasFavorite) {
      launchFavorites.value.splice(idx, 1);
    } else {
      launchFavorites.value.unshift(id);
    }
    writeLaunchIds(LAUNCH_FAV_KEY, launchFavorites.value);
    try {
      const isFav = await toggleLaunchFavoriteApi(id);
      // 以服务端返回的最终状态为准，避免并发导致本地状态不一致
      const nowFavorite = isFav === true || isFav === 'true';
      const curIdx = launchFavorites.value.indexOf(id);
      if (nowFavorite && curIdx < 0) {
        launchFavorites.value.unshift(id);
      } else if (!nowFavorite && curIdx >= 0) {
        launchFavorites.value.splice(curIdx, 1);
      }
      writeLaunchIds(LAUNCH_FAV_KEY, launchFavorites.value);
    } catch {
      // 接口失败回滚乐观更新
      const rollbackIdx = launchFavorites.value.indexOf(id);
      if (wasFavorite && rollbackIdx < 0) {
        launchFavorites.value.unshift(id);
      } else if (!wasFavorite && rollbackIdx >= 0) {
        launchFavorites.value.splice(rollbackIdx, 1);
      }
      writeLaunchIds(LAUNCH_FAV_KEY, launchFavorites.value);
      ElMessage.warning(bt('bpm.k0735'));
    }
  };

  const recordRecentLaunch = (processId: any) => {
    if (processId == null) return;
    const id = String(processId);
    const next = [id, ...launchRecent.value.filter((v) => v !== id)].slice(0, 12);
    launchRecent.value = next;
    writeLaunchIds(LAUNCH_RECENT_KEY, next);
    recordLaunchRecentApi(id).catch(() => undefined);
  };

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
    processCategoryId: undefined as number | undefined,
    timeRange: [] as string[],
    timeout: false,
  });
  const categoryFilterOptions = ref<Array<{ label: string; value: number }>>([]);

  const loadCategoryFilterOptions = async () => {
    try {
      const res: any = await bpmProcessApi.progressListCategoryApi({});
      const list = Array.isArray(res) ? res : res?.data || res?.list || [];
      const options: Array<{ label: string; value: number }> = [];
      const walk = (nodes: any[], depth = 0) => {
        (nodes || []).forEach((node: any) => {
          if (!node) return;
          if (node.categoryId !== undefined && node.categoryId !== null) {
            options.push({
              label: `${'　'.repeat(depth)}${node.categoryName || node.categoryId}`,
              value: node.categoryId,
            });
          }
          if (Array.isArray(node.children) && node.children.length) walk(node.children, depth + 1);
        });
      };
      walk(list);
      categoryFilterOptions.value = options;
    } catch {
      categoryFilterOptions.value = [];
    }
  };

  const isRowTimeout = (row: any): boolean => {
    if (!row) return false;
    if (Number(row.instanceState) === 4) return true;
    if (Number(row.instanceState) !== 0) return false;
    const expire = row.expireTime;
    if (!expire) return false;
    const ts = typeof expire === 'number' ? expire : new Date(String(expire).replace(/-/g, '/')).getTime();
    return !Number.isNaN(ts) && ts > 0 && ts < Date.now();
  };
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

  // 打印二维码/外部链接携带 instanceId 时，直接打开对应流程详情
  const syncDetailFromRoute = () => {
    const qInstanceId = String(route.query.instanceId || '');
    if (qInstanceId) {
      detailRow.value = { instanceId: qInstanceId };
      detailVisible.value = true;
    }
  };
  watch(
    () => route.query.instanceId,
    () => {
      syncDetailFromRoute();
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
          processId: selectedModelId.value || undefined,
          processName: filterForm.processName || undefined,
          createBy: activeTab.value !== 'myApplication' ? (filterForm.createBy || undefined) : undefined,
          instanceState: filterForm.instanceState,
          processCategoryId: filterForm.processCategoryId || undefined,
          beginTime: filterForm.timeRange?.[0] || undefined,
          endTime: filterForm.timeRange?.[1] || undefined,
          timeout: filterForm.timeout ? true : undefined,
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
    selectedModelId.value = '';
    selectedModelKey.value = '';
    selectedModelName.value = '';
    filterForm.processName = '';
    filterForm.createBy = '';
    filterForm.instanceState = undefined;
    filterForm.processCategoryId = undefined;
    filterForm.timeRange = [];
    filterForm.timeout = false;
    handleSearch();
  };

  const handleTabChange = (tabName: string) => {
    window.history.replaceState(window.history.state, '', `/bpm/center?tab=${tabName}`);
    selectedPendingRows.value = [];
    keyword.value = '';
    selectedModelId.value = '';
    selectedModelKey.value = '';
    selectedModelName.value = '';
    filterForm.processName = '';
    filterForm.createBy = '';
    filterForm.instanceState = undefined;
    filterForm.processCategoryId = undefined;
    filterForm.timeRange = [];
    filterForm.timeout = false;
    pagination.page = 1;
    loadTabTable();
    loadSidebarModels();
  };

  const switchToLaunch = () => {
    activeTab.value = 'launch';
    handleTabChange('launch');
  };

  const openLaunchDrawer = (proc: any) => {
    currentRecord.value = proc;
    drawerVisible.value = true;
  };

  const loadCategoryTree = async () => {
    try {
      const res: any = await bpmProcessApi.progressListCategoryApi({});
      categoryTree.value = Array.isArray(res) ? res : [];
    } catch {
      categoryTree.value = [];
    }
  };

  const loadSidebarModels = async () => {
    if (activeTab.value === 'launch') {
      tabModelStats.value = new Map();
      return;
    }
    sidebarLoading.value = true;
    try {
      if (!categoryTree.value.length) {
        await loadCategoryTree();
      }
      const req = { page: 1, pageSize: 100, data: {} as Record<string, any> };
      let res: any = null;
      if (activeTab.value === 'pendingApproval') {
        res = await processTaskPagePendingApprovalApi(req);
      } else if (activeTab.value === 'myApplication') {
        res = await processTaskPageMyApplicationApi(req);
      } else if (activeTab.value === 'myReceived') {
        res = await processTaskPageMyReceivedApi(req);
      } else if (activeTab.value === 'approved') {
        res = await processTaskPageApprovedApi(req);
      } else if (activeTab.value === 'draft') {
        res = await processTaskPageMyApplicationApi({ page: 1, pageSize: 100, data: { instanceState: -1 } });
      }
      const records = res?.records || res?.list || [];
      const map = new Map<string, { count: number; processId: string; processName: string; processIcon?: string; processKey: string }>();
      records.forEach((r: any) => {
        const pid = r.processId ? String(r.processId) : '';
        const key = pid || r.businessKey || String(r.processModeName || '');
        if (!key) return;
        const modelName = r.processModeName || r.processName || `模型 #${key}`;
        if (!map.has(key)) {
          map.set(key, {
            processId: pid,
            processKey: r.businessKey || key,
            processName: modelName,
            processIcon: r.processIcon,
            count: 1,
          });
        } else {
          map.get(key)!.count += 1;
        }
      });
      tabModelStats.value = map;
    } catch {
      tabModelStats.value = new Map();
    } finally {
      sidebarLoading.value = false;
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

  const filteredSidebarTree = computed(() => {
    const kw = keyword.value.trim().toLowerCase();
    const stats = tabModelStats.value;
    const matchedKeys = new Set<string>();

    const buildNode = (cat: any, parentMatched: boolean): any | null => {
      const catLabel = String(cat.categoryName || '未分类');
      const catMatches = !kw || parentMatched || catLabel.toLowerCase().includes(kw);
      const children: any[] = [];

      if (Array.isArray(cat.children)) {
        cat.children.forEach((sub: any) => {
          const built = buildNode(sub, catMatches);
          if (built) children.push(built);
        });
      }

      if (Array.isArray(cat.processList)) {
        cat.processList.forEach((p: any) => {
          const pid = p.processId ? String(p.processId) : '';
          const pKey = p.processKey || pid;
          const stat = (pid && stats.get(pid)) || (pKey && stats.get(pKey));
          const statMapKey = pid && stats.has(pid) ? pid : pKey;
          if (!stat || stat.count <= 0) return;
          const modelName = p.processName || stat.processName;
          const modelMatches = !kw || catMatches || modelName.toLowerCase().includes(kw) || pKey.toLowerCase().includes(kw);
          if (!modelMatches) return;
          matchedKeys.add(statMapKey);
          children.push({
            nodeKey: `model_${pid || pKey}`,
            isCategory: false,
            label: modelName,
            processId: pid,
            processKey: pKey,
            processIcon: p.processIcon || stat.processIcon,
            count: stat.count,
          });
        });
      }

      if (!children.length) return null;
      const totalCount = children.reduce((sum, c) => sum + (c.isCategory ? c.totalCount : c.count), 0);
      return {
        nodeKey: `cat_${cat.categoryId || catLabel}`,
        isCategory: true,
        label: catLabel,
        totalCount,
        children,
      };
    };

    const tree: any[] = [];
    (categoryTree.value || []).forEach((cat: any) => {
      const built = buildNode(cat, false);
      if (built) tree.push(built);
    });

    const orphanChildren: any[] = [];
    stats.forEach((stat, key) => {
      if (matchedKeys.has(key) || stat.count <= 0) return;
      if (!kw || stat.processName.toLowerCase().includes(kw) || key.toLowerCase().includes(kw)) {
        orphanChildren.push({
          nodeKey: `model_${key}`,
          isCategory: false,
          label: stat.processName,
          processId: stat.processId,
          processKey: stat.processKey || key,
          processIcon: stat.processIcon,
          count: stat.count,
        });
      }
    });
    if (orphanChildren.length) {
      tree.push({
        nodeKey: 'cat_other',
        isCategory: true,
        label: bt('bpm.k0194'),
        totalCount: orphanChildren.reduce((s, c) => s + c.count, 0),
        children: orphanChildren,
      });
    }
    return tree;
  });

  const filteredDraftList = computed(() => {
    const kw = filterForm.processName.trim().toLowerCase();
    return draftList.value.filter((d) => {
      if (selectedModelId.value && String(d.processId || '') !== selectedModelId.value && d.processModeName !== selectedModelName.value) return false;
      if (kw && !String(d.processName || '').toLowerCase().includes(kw)) return false;
      return true;
    });
  });

  const toggleSidebarModel = (modelNode: any) => {
    if (selectedModelKey.value === modelNode.processKey) {
      clearSelectedModel();
      return;
    }
    selectedModelId.value = modelNode.processId || '';
    selectedModelKey.value = modelNode.processKey || '';
    selectedModelName.value = modelNode.label || '';
    handleSearch();
  };

  const clearSelectedModel = () => {
    selectedModelId.value = '';
    selectedModelKey.value = '';
    selectedModelName.value = '';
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
    try {
      await ElMessageBox.confirm(`确认删除草稿「${row.processName}」？`, bt('bpm.k0700'), { type: 'warning' });
    } catch {
      return;
    }
    await processInstanceRemoveApi(row.instanceId);
    ElMessage.success(bt('bpm.k1113'));
    loadDrafts();
  };

  const onDetailSuccess = () => {
    detailVisible.value = false;
    loadTabTable();
    loadPendingCount();
    loadTabCounts();
    loadSidebarModels();
    loadDrafts();
  };

  const onDrawerUpdated = () => {
    if (currentRecord.value?.processId != null) {
      recordRecentLaunch(currentRecord.value.processId);
    }
    loadPendingCount();
    loadTabCounts();
    loadSidebarModels();
    loadDrafts();
    if (activeTab.value !== 'launch') {
      loadTabTable();
    }
  };

  onMounted(() => {
    syncTabFromRoute();
    loadSidebarModels();
    loadPendingCount();
    loadTabCounts();
    loadDrafts();
    loadLaunchList();
    loadLaunchOverview();
    loadCategoryFilterOptions();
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
    border: 1px solid var(--el-border-color-lighter);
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
    border: 1px solid var(--el-border-color-lighter);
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
    border-bottom: 1px solid var(--el-border-color-lighter);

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
    border: 1px solid var(--el-border-color-lighter);
    border-radius: 999px;
    background: var(--el-fill-color-light);
    color: var(--el-text-color-regular);
    font-size: 12.5px;
    font-weight: 500;
    cursor: pointer;
    transition: all 150ms ease;

    &:hover:not(.is-active) {
      border-color: var(--el-border-color);
      color: var(--el-text-color-primary);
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
      color: var(--el-text-color-primary);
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

  .launch-fav-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    width: 26px;
    height: 26px;
    border: none;
    border-radius: 8px;
    background: transparent;
    color: #cbd5e1;
    cursor: pointer;
    transition: color 160ms ease, background-color 160ms ease;

    &:hover {
      background: #fef3c7;
      color: #f59e0b;
    }

    &.is-active {
      color: #f59e0b;
    }
  }

  .quick-launch-section .category-section__title {
    color: #b45309;
  }

  .launch-process-card {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 15px 16px;
    border: 1px solid var(--el-border-color-lighter);
    border-radius: 12px;
    background: var(--el-bg-color);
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
      color: var(--el-text-color-primary);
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
    border: 1px solid var(--el-border-color-lighter);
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
    border-bottom: 1px solid var(--el-border-color-lighter);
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
    border: 1px solid var(--el-border-color-lighter);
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
    border-top: 1px solid var(--el-border-color-lighter);
    text-align: center;
  }

  .process-center-main {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    background: var(--el-bg-color);
    border: 1px solid var(--el-border-color-lighter);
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

  .action-link-btn {
    padding: 0 4px;
    margin: 0;
    white-space: nowrap;
  }

  :deep(.el-table td.el-table-fixed-column--right),
  :deep(.el-table th.el-table-fixed-column--right) {
    background-color: #ffffff !important;
    z-index: 3 !important;
  }

  :deep(.el-table th.el-table-fixed-column--right) {
    background-color: #f8fafc !important;
    z-index: 5 !important;
  }

  :deep(.el-table--striped .el-table__body tr.el-table__row--striped td.el-table-fixed-column--right) {
    background-color: #f8fafc !important;
    z-index: 3 !important;
  }

  :deep(.el-table__body tr:hover > td.el-table-fixed-column--right) {
    background-color: #f1f5f9 !important;
  }

  :deep(.el-table th.el-table-fixed-column--right .cell),
  :deep(.el-table td.el-table-fixed-column--right .cell) {
    background: transparent;
  }

  .sidebar-model-tree {
    background: transparent;

    :deep(.el-tree-node__content) {
      height: auto;
      padding: 2px 4px;
      border-radius: 8px;
      background: transparent !important;
    }
  }

  .tree-category-node {
    display: flex;
    align-items: center;
    gap: 6px;
    width: 100%;
    padding: 4px 2px;
    font-size: 12px;
  }

  .tree-model-node {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 6px 8px;
    border-radius: 8px;
    border: 1px solid transparent;
    cursor: pointer;
    transition: all 0.15s ease;

    &:hover {
      background: var(--el-fill-color-light);
      border-color: var(--el-border-color-lighter);
    }

    &.is-active {
      background: var(--el-color-primary-light-9);
      border-color: var(--el-color-primary-light-5);
    }
  }
</style>
<style lang="scss">
.proxy-drawer-popper {
  z-index: 9999 !important;
}
</style>
