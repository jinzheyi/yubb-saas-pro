<template>
  <div class="process-monitor-page">
    <!-- 积压告警 -->
    <el-alert
      v-for="(alert, idx) in monitorAlerts"
      :key="idx"
      :title="alert.message"
      :type="alert.level === 'error' ? 'error' : 'warning'"
      show-icon
      :closable="false"
      class="monitor-alert-banner"
    />

    <!-- SLA & 健康度统计条 -->
    <div class="monitor-metrics-strip">
      <div class="metric-card" :class="{ active: activeMetricFilter === 'running' }" @click="filterByMetric('running', [0])">
        <div class="metric-label">
          {{ $t('bpm.k1349') }}
          <el-tooltip :content="METRIC_TIPS.running" placement="top">
            <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
          </el-tooltip>
        </div>
        <div class="metric-value primary">{{ metrics.runningCount }}</div>
        <div class="metric-sub">{{ $t('bpm.monitorRunningSub', { count: metrics.runningOverdueCount }) }}</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'timeout' }" @click="filterByMetric('timeout', [4])">
        <div class="metric-label">
          {{ $t('bpm.k1315') }}
          <el-tooltip :content="METRIC_TIPS.timeout" placement="top">
            <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
          </el-tooltip>
        </div>
        <div class="metric-value warning">{{ metrics.timeoutCount }}</div>
        <div class="metric-sub">{{ $t('bpm.monitorTimeoutSub', { closed: metrics.timeoutClosedCount, overdue: metrics.runningOverdueCount }) }}</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'trigger' }" @click="filterByMetric('trigger', [])">
        <div class="metric-label">
          {{ $t('bpm.k1147') }}
          <el-tooltip :content="`${METRIC_TIPS.triggerError} ${METRIC_TIPS.triggerSuccessRate}`" placement="top">
            <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
          </el-tooltip>
        </div>
        <div class="metric-value danger">{{ metrics.triggerErrorCount }}</div>
        <div class="metric-sub">{{ $t('bpm.monitorTriggerSub', { rate: formatRate(metrics.triggerSuccessRate), dead: metrics.triggerDeadLetterCount }) }}</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'completed' }" @click="filterByMetric('completed', [1])">
        <div class="metric-label">
          {{ $t('bpm.k0511') }}
          <el-tooltip :content="`${METRIC_TIPS.completed} ${METRIC_TIPS.avgDuration}`" placement="top">
            <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
          </el-tooltip>
        </div>
        <div class="metric-value success">{{ metrics.completedCount }} <span class="metric-unit">/ {{ formatDurationMinutes(metrics.avgDurationMinutes) }}</span></div>
        <div class="metric-sub">{{ $t('bpm.k0955') }}</div>
      </div>
      <div class="metric-card">
        <div class="metric-label">
          {{ $t('bpm.k1094') }}
          <el-tooltip :content="METRIC_TIPS.autoPassRate" placement="top">
            <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
          </el-tooltip>
        </div>
        <div class="metric-value primary">{{ formatRate(metrics.autoPassRate) }}</div>
        <div class="metric-sub">{{ $t('bpm.monitorAutoPassSub', { auto: metrics.autoPassCount, total: metrics.handledTaskCount }) }}</div>
      </div>
    </div>

    <!-- 7 日趋势 + 节点耗时入口 -->
    <div class="monitor-insight-row">
      <div class="insight-card trend-card">
        <div class="insight-header">
          <span class="insight-title">
            {{ $t('bpm.k1353') }}
            <el-tooltip :content="METRIC_TIPS.trend" placement="top">
              <el-icon class="metric-tip" @click.stop><QuestionFilled /></el-icon>
            </el-tooltip>
          </span>
          <span class="trend-legend">
            <i class="legend-dot started"></i>{{ $t('bpm.k0269') }}
            <i class="legend-dot completed"></i>{{ $t('bpm.k0240') }}
          </span>
        </div>
        <div v-if="trendBars.length" class="trend-bars">
          <div
            v-for="item in trendBars"
            :key="item.date"
            class="trend-col"
            :title="$t('bpm.monitorTrendTitle', { date: item.date, started: item.startedCount, completed: item.completedCount, rejected: item.rejectedCount, timeout: item.timeoutCount })"
          >
            <div class="trend-bar-pair">
              <div class="trend-bar started" :style="{ height: item.startedHeight + '%' }"></div>
              <div class="trend-bar completed" :style="{ height: item.completedHeight + '%' }"></div>
            </div>
            <div class="trend-date">{{ item.shortDate }}</div>
          </div>
        </div>
        <el-empty v-else :description="$t('bpm.k0805')" :image-size="48" />
      </div>
      <div class="insight-card node-card">
        <div class="insight-header">
          <span class="insight-title">{{ $t('bpm.k1109') }}</span>
          <el-button type="primary" link @click="openNodeDuration">{{ $t('ui.viewDetail') }}</el-button>
        </div>
        <div v-if="topNodeDurations.length" class="node-top-list">
          <div v-for="(item, idx) in topNodeDurations" :key="item.nodeKey || idx" class="node-top-item">
            <span class="node-top-name">{{ item.nodeName || item.nodeKey }}</span>
            <span class="node-top-meta">{{ $t('bpm.monitorNodeMeta', { count: item.taskCount, avg: formatDurationMinutes(item.avgDurationMinutes), max: formatDurationMinutes(item.maxDurationMinutes) }) }}</span>
          </div>
        </div>
        <el-empty v-else :description="$t('bpm.k0802')" :image-size="48" />
      </div>
    </div>

    <BasicTable @register="registerTable" :showIndexColumn="true" :indexColumnProps="indexColumnProps">
      <template #bodyCell="{ column, record }">
        <template v-if="column.key === 'instanceState'">
          <span>
            {{ handleState(record.instanceState) }}
          </span>
        </template>
        <template v-if="column.key === 'taskActorList'">
          <span v-if="record?.taskActorList && record?.taskActorList.length > 0">
            {{record.taskActorList?.map(e => e.actorName).join('、')}}
          </span>
          <span v-else>{{ $t('bpm.k0766') }}</span>
        </template>
      </template>
      <!--操作栏-->
      <template #action="{ record }">
        <div class="monitor-action-wrap">
          <TableAction :actions="getTableAction(record)" />
          <el-dropdown trigger="click" @command="(cmd) => handleMoreCommand(cmd, record)">
            <el-button link type="primary" size="small">
              {{ $t('bpm.k0810') }}<el-icon class="el-icon--right"><ArrowDown /></el-icon>
            </el-button>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item v-hasPermi="['bpm:monitor:operate']" command="cc">{{ $t('ui.cc') }}</el-dropdown-item>
                <el-dropdown-item v-hasPermi="['bpm:monitor:query']" command="variable">{{ $t('bpm.k0886') }}</el-dropdown-item>
                <el-dropdown-item v-hasPermi="['bpm:monitor:query']" command="audit">{{ $t('bpm.k0535') }}</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" v-hasPermi="['bpm:monitor:operate']" command="urge">{{ $t('bpm.k0991') }}</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" v-hasPermi="['bpm:monitor:operate']" command="forceArchive">{{ $t('bpm.k0569') }}</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" v-hasPermi="['bpm:monitor:operate']" command="terminate" divided>{{ $t('bpm.k1051') }}</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" v-hasPermi="['bpm:monitor:operate']" command="destroy">{{ $t('bpm.k0126') }}</el-dropdown-item>
                <el-dropdown-item v-if="[2, 3, 4, 5].includes(Number(record.instanceState))" v-hasPermi="['bpm:monitor:operate']" command="resume" divided>{{ $t('bpm.k0355') }}</el-dropdown-item>
                <el-dropdown-item v-hasPermi="['bpm:monitor:delete']" command="remove" divided style="color: #dc2626">{{ $t('bpm.k0223') }}</el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
        </div>
      </template>
    </BasicTable>
    <!-- 表单区域 -->
    <ProcessEditorModal @register="registerModal" @success="handleSuccess"/> 
    <!-- 允许抄送 -->
    <make-copy-dialog v-if="makeCopyVisible" :instanceId="itemInstanceId" type="monitor" v-model="makeCopyVisible" :task-id="''" @success-cb="handleSuccess"/>
    <!-- 转交审批弹窗 -->
    <deliver-to-review-dialog
      v-if="deliverToVisible"
      v-model="deliverToVisible"
      :taskIdList="itemTaskList"
      :instanceId="itemInstanceId"
       type="monitor"
      @success-cb="handleSuccess"
    />
    <!-- 跳转弹窗 -->
    <JumpApproveDialog v-if="rollbackVisible" v-model="rollbackVisible" :taskId="itemTaskId" :instanceId="itemInstanceId" @success-cb="handleSuccess"/>

    <!-- 流程详情抽屉（穿透至 ApprovalDetailItem） -->
    <el-drawer v-model="detailVisible" :title="$t('bpm.k0896')" size="72%" destroy-on-close>
      <ApprovalDetailItem
        v-if="detailVisible && detailRecord"
        :instanceId="String(detailRecord.instanceId)"
        :taskId="String(detailRecord.taskId?.length ? detailRecord.taskId[0] : '')"
        :instanceState="String(detailRecord.instanceState ?? '')"
        @success="() => { detailVisible = false; handleSuccess(); }"
        @close="detailVisible = false"
      />
    </el-drawer>

    <!-- 流程变量查看弹窗 -->
    <el-dialog v-model="variableVisible" :title="$t('bpm.k0916')" width="680px" destroy-on-close>
      <pre class="json-preview-box">{{ variableJson }}</pre>
    </el-dialog>

    <!-- 运维干预审计日志弹窗 -->
    <el-dialog v-model="auditVisible" :title="$t('bpm.k1347')" width="760px" destroy-on-close>
      <el-timeline v-if="auditLogs.length > 0">
        <el-timeline-item
          v-for="item in auditLogs"
          :key="item.id"
          :timestamp="item.createTime"
          placement="top"
        >
          <div class="audit-card">
            <div class="audit-header">
              <el-tag size="small" type="warning">{{ ACTION_LABEL_MAP[item.actionType] || item.actionType }}</el-tag>
              <el-tag size="small" type="info" effect="plain">{{ HOOK_TYPE_LABEL_MAP[item.hookType] || $t('bpm.k1346') }}</el-tag>
              <span class="audit-operator">操作人：{{ item.operatorName || item.operatorId || $t('bpm.k1037') }}</span>
              <span v-if="item.traceId" class="audit-trace">
                traceId：{{ item.traceId }}
                <el-button link type="primary" size="small" @click="openTraceChain(item.traceId)">{{ $t('bpm.k0845') }}</el-button>
              </span>
            </div>
            <div v-if="item.reason" class="audit-reason">原因：{{ item.reason }}</div>
            <div v-if="item.diff && item.diff.length" class="audit-diff-table">
              <el-table :data="item.diff" size="small" border max-height="260">
                <el-table-column prop="field" :label="$t('bpm.k0426')" width="150" show-overflow-tooltip />
                <el-table-column prop="before" :label="$t('bpm.k0296')" show-overflow-tooltip />
                <el-table-column prop="after" :label="$t('bpm.k0298')" show-overflow-tooltip />
                <el-table-column :label="$t('ui.status')" width="76" align="center">
                  <template #default="{ row }">
                    <el-tag v-if="row.changed" size="small" type="warning">{{ $t('bpm.k0295') }}</el-tag>
                    <span v-else class="audit-unchanged">{{ $t('bpm.k0817') }}</span>
                  </template>
                </el-table-column>
              </el-table>
            </div>
            <details v-if="item.beforeJson || item.afterJson" class="audit-diff">
              <summary>{{ $t('bpm.k0844') }}</summary>
              <div v-if="item.beforeJson" class="diff-block"><strong>{{ $t('bpm.k0297') }}</strong><pre>{{ item.beforeJson }}</pre></div>
              <div v-if="item.afterJson" class="diff-block"><strong>{{ $t('bpm.k0299') }}</strong><pre>{{ item.afterJson }}</pre></div>
            </details>
          </div>
        </el-timeline-item>
      </el-timeline>
      <el-empty v-else :description="$t('bpm.k0806')" />
    </el-dialog>

    <!-- 节点耗时/瓶颈分析弹窗 -->
    <el-dialog v-model="nodeDurationVisible" :title="$t('bpm.k1109')" width="760px" destroy-on-close>
      <div class="node-duration-toolbar">
        <el-radio-group v-model="nodeDurationDays" size="small" @change="loadNodeDuration">
          <el-radio-button :value="7">{{ $t('bpm.k1352') }}</el-radio-button>
          <el-radio-button :value="30">{{ $t('bpm.k1351') }}</el-radio-button>
          <el-radio-button :value="90">{{ $t('bpm.k1354') }}</el-radio-button>
        </el-radio-group>
        <span class="node-duration-tip">{{ METRIC_TIPS.nodeDuration }}</span>
      </div>
      <el-table v-loading="nodeDurationLoading" :data="nodeDurationList" size="small" border max-height="420">
        <el-table-column type="index" label="#" width="50" align="center" />
        <el-table-column prop="nodeName" :label="$t('ui.nodeName')" min-width="160" show-overflow-tooltip>
          <template #default="{ row, $index }">
            <span>{{ row.nodeName || row.nodeKey }}</span>
            <el-tag v-if="$index === 0 && nodeDurationList.length > 1" size="small" type="danger" class="ml-2">{{ $t('bpm.k0966') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="taskCount" :label="$t('bpm.k0116')" width="80" align="center" />
        <el-table-column :label="$t('bpm.k0537')" width="130" align="right">
          <template #default="{ row }">{{ formatDurationMinutes(row.avgDurationMinutes) }}</template>
        </el-table-column>
        <el-table-column :label="$t('bpm.k0812')" width="130" align="right">
          <template #default="{ row }">{{ formatDurationMinutes(row.maxDurationMinutes) }}</template>
        </el-table-column>
        <el-table-column :label="$t('bpm.k0813')" width="130" align="right">
          <template #default="{ row }">{{ formatDurationMinutes(row.minDurationMinutes) }}</template>
        </el-table-column>
      </el-table>
      <el-empty v-if="!nodeDurationLoading && !nodeDurationList.length" :description="$t('bpm.k0636')" :image-size="60" />
    </el-dialog>

    <!-- 按 traceId 查看同链路日志弹窗 -->
    <el-dialog v-model="traceVisible" :title="`链路追踪 - ${traceId}`" width="820px" destroy-on-close>
      <div v-loading="traceLoading">
        <div class="trace-section-title">审计日志（{{ traceData.auditLogs.length }}）</div>
        <el-timeline v-if="traceData.auditLogs.length">
          <el-timeline-item v-for="item in traceData.auditLogs" :key="'a' + item.id" :timestamp="item.createTime" placement="top">
            <el-tag size="small" type="warning">{{ ACTION_LABEL_MAP[item.actionType] || item.actionType }}</el-tag>
            <span class="audit-operator"> 操作人：{{ item.operatorName || item.operatorId || $t('bpm.k1037') }}</span>
            <span v-if="item.reason" class="trace-reason"> 原因：{{ item.reason }}</span>
          </el-timeline-item>
        </el-timeline>
        <el-empty v-else :description="$t('bpm.k1182')" :image-size="48" />
        <div class="trace-section-title">触发器执行日志（{{ traceData.triggerLogs.length }}）</div>
        <el-table v-if="traceData.triggerLogs.length" :data="traceData.triggerLogs" size="small" border max-height="260">
          <el-table-column prop="nodeName" :label="$t('ui.node')" width="130" show-overflow-tooltip />
          <el-table-column prop="actionCode" :label="$t('bpm.k0244')" width="120" show-overflow-tooltip />
          <el-table-column :label="$t('ui.status')" width="90" align="center">
            <template #default="{ row }">
              <el-tag size="small" :type="row.execStatus === 1 ? 'success' : row.execStatus === 3 ? 'danger' : 'warning'">
                {{ TRIGGER_STATUS_MAP[row.execStatus] || row.execStatus }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column prop="retryCount" :label="$t('bpm.k1437')" width="70" align="center" />
          <el-table-column prop="createTime" :label="$t('bpm.k0773')" width="170" />
          <el-table-column prop="errorMsg" :label="$t('bpm.k0560')" show-overflow-tooltip />
        </el-table>
        <el-empty v-else :description="$t('bpm.k1183')" :image-size="48" />
      </div>
    </el-dialog>
  </div>
</template>

<script lang="ts" setup>
  defineOptions({ name: 'BpmMonitor' })
  import { BasicTable, TableAction } from '@/components/BpmTable';
  import { useModal } from '@/components/Modal';
  import { useListPage } from '@/hooks/system/useListPage';
  import { searchFormSchema, columnsList } from './data';
  import { buildAuditDiff } from './auditDiff';
  import { getDictItems } from '@/api/common/api';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import { ArrowDown } from '@element-plus/icons-vue';
  import {
    list,
    getMonitorMetrics,
    getMonitorTrend,
    getNodeDuration,
    getTraceChain,
    getMonitorAuditLogs,
    getInstanceVariables,
    terminateInstance,
    forceArchiveInstance,
    urgeInstance,
    resumeInstance,
    destroyInstance,
    removeInstances,
  } from './api';
  import {
    METRIC_TIPS,
    formatDurationMinutes,
    formatRate,
    buildTrendBars,
    buildMonitorAlerts,
    sortNodeDurations,
  } from './monitorMetrics';
  import { useListCacheStore } from '@/store/modules/listCache';
  import { useListCache } from '@/hooks/system/useListCache';
  import { computed, onDeactivated, onMounted, ref } from 'vue';

  // 页面切走/隐藏时关闭全部弹层，防止 keep-alive 缓存下 teleport 残留遮挡新页面
  onDeactivated(() => {
    makeCopyVisible.value = false
    deliverToVisible.value = false
    rollbackVisible.value = false
    detailVisible.value = false
    variableVisible.value = false
    auditVisible.value = false
    nodeDurationVisible.value = false
    traceVisible.value = false
  })

  import useTaskProcessStore from '@/store/modules/taskProcess';
  import ProcessEditorModal from './processEditorModal.vue'
  import makeCopyDialog from '@/views/bpm/approve/components/makeCopyDialog.vue';
  import DeliverToReviewDialog from '@/views/bpm/approve/components/deliverToReviewDialog.vue';
  import JumpApproveDialog from './jumpApproveDialog.vue'
  import ApprovalDetailItem from '@/views/bpm/approve/components/approvalDetailItem.vue';
import { bt } from '@/utils/bpmI18n'
  const listCacheStore = useListCacheStore();
  const taskProcessInfo = useTaskProcessStore();

  const makeCopyVisible = ref(false)
  const deliverToVisible = ref(false)
  const rollbackVisible = ref(false)
  const itemInstanceId = ref()
  const itemTaskList = ref([])//未操作者list
  const itemTaskId = ref('')
  //注册model
  const [registerModal, { openModal }] = useModal();

  const activeMetricFilter = ref('');

  //注册table数据
  const { tableContext } = useListPage({
    tableProps: {
      title: bt('bpm.k0908'),
      api: list,
      showTableSetting: false,
      beforeFetch: (params) => {
        const { processName, currentNodeName, instanceId, instanceState, businessData, createId, beginTime, endTime, processCategoryId, processId, timeoutFilter, pageNo, pageSize } = params;
        params.column = ''
        params.order = ''
        params.data = {}
        params.page = pageNo
        let queryParam = Object.assign({}, params);
        listCacheStore.setCacheInfo('processMonitor', queryParam);
        queryParam.data.processName = processName
        queryParam.data.businessData = businessData
        queryParam.data.currentNodeName = currentNodeName
        queryParam.data.instanceId = instanceId
        queryParam.data.createId = createId
        queryParam.data.beginTime = beginTime
        queryParam.data.endTime = endTime
        queryParam.data.processCategoryId = processCategoryId
        queryParam.data.processId = processId
        // queryParam.data.completed = completed
        queryParam.data.instanceState = Array.isArray(instanceState)
          ? instanceState
          : instanceState
            ? String(instanceState).split(',')
            : []
        // 指标卡“触发器异常/待重试”下钻：只筛选存在失败触发器日志的实例
        if (activeMetricFilter.value === 'trigger') {
          queryParam.data.triggerError = true;
        }
        // 超时筛选：已超时终止或审批中已超过期望完成时间
        if (activeMetricFilter.value === 'timeout' || timeoutFilter === '1') {
          queryParam.data.timeout = true;
        }
        return queryParam;
      },
      columns: columnsList,
      formConfig: {
        labelWidth: 180,
        autoAdvancedCol: 4,
        showAdvancedButton: false,
        schemas: searchFormSchema,
        autoSubmitOnEnter: true,
        fieldMapToNumber: [],
      },
      actionColumn: {
        width: 240,
        fixed: 'right',
      },
    },
  });

  const INSTANCE_STATE_MAP: Record<string, string> = {
    '-3': '作废',
    '-2': '已暂停',
    '-1': '暂存待审',
    '0': '审批中',
    '1': '审批完成',
    '2': '审批拒绝',
    '3': '撤销审批',
    '4': '超时结束',
    '5': '强制终止',
    '6': '自动通过',
    '7': '自动拒绝',
  }
  const handleState = (state) => {
    const key = String(state ?? '');
    return INSTANCE_STATE_MAP[key] || key;
  }

  /**
   * 序号列配置
   */
  const indexColumnProps = {
    dataIndex: 'index',
    width: '15px',
  };

  const [registerTable, { reload, getForm, setPagination }] = tableContext;
  const { restoreCache, getStoreCache } = useListCache({
    cacheName: 'processMonitor',
    form: getForm,
    pagination: setPagination,
    stateFields: [],
  });

  /**
   * 新增事件
   */
  function handleAdd() {
    openModal(true, {
      isUpdate: false,
      showFooter: true,
    });
  }

  /**
   * 流程数据修改
   */
  async function onEdit(record: Recordable) {
    // taskProcessInfo.setCurrentTaskRow(record);
    openModal(true, {
      record,
      isUpdate: true,
      showFooter: true,
    });
  }

  /**
   * 模型修改
   * @param record 当前行数据
   */
  async function onModelEdit(record: Recordable) {
    // 调用详情API获取完整数据
    // await queryById({ id: record.id }, (data) => {
    //   // 复用编辑表单，但设置为只读
    //   openModal(true, {
    //     record: data,
    //     isUpdate: true,
    //     showFooter: false,
    //     isDetail: true,
    //   });
    // });
  }

  /**
   * 删除事件
   */
  async function handleDelete(record) {
    // await deleteOne({ id: record.id }, handleSuccess);
  }
  const metrics = ref({
    runningCount: 0,
    runningOverdueCount: 0,
    timeoutClosedCount: 0,
    timeoutCount: 0,
    triggerErrorCount: 0,
    triggerTotalCount: 0,
    triggerSuccessCount: 0,
    triggerSuccessRate: 100,
    triggerDeadLetterCount: 0,
    completedCount: 0,
    avgDurationMinutes: 0,
    autoPassCount: 0,
    handledTaskCount: 0,
    autoPassRate: 0,
  });
  const monitorAlerts = computed(() => buildMonitorAlerts(metrics.value));
  const trend = ref<any[]>([]);
  const trendBars = computed(() => buildTrendBars(trend.value));
  const nodeDurationVisible = ref(false);
  const nodeDurationLoading = ref(false);
  const nodeDurationDays = ref(30);
  const nodeDurationList = ref<any[]>([]);
  const topNodeDurations = computed(() => sortNodeDurations(nodeDurationList.value).slice(0, 3));
  const traceVisible = ref(false);
  const traceLoading = ref(false);
  const traceId = ref('');
  const traceData = ref<{ auditLogs: any[]; triggerLogs: any[]; instanceIds: any[]; taskIds: any[] }>({
    auditLogs: [],
    triggerLogs: [],
    instanceIds: [],
    taskIds: [],
  });
  const detailVisible = ref(false);
  const detailRecord = ref<any>(null);
  const variableVisible = ref(false);
  const variableJson = ref('');
  const auditVisible = ref(false);
  const auditLogs = ref<any[]>([]);
  const ACTION_LABEL_MAP: Record<string, string> = {
    MONITOR_EDIT_FORM: '修改表单数据',
    MONITOR_EDIT_MODEL: '修改流程模型',
    MONITOR_EDIT_INFO: '修改流程基础信息',
    MONITOR_JUMP: '强制跳转节点',
    MONITOR_TRANSFER: '运维转交任务',
    MONITOR_FORCE_ARCHIVE: '强制归档实例（自动通过全部在途任务）',
    MONITOR_TERMINATE: '强制终止实例',
    MONITOR_RESUME: '唤醒恢复实例',
    MONITOR_DESTROY: '作废实例',
    MONITOR_REMOVE: '删除实例',
    MONITOR_CC: '运维抄送',
    MONITOR_ALERT: '监控告警',
    TIMEOUT_ESCALATE: '超时自动升级主管',
    TIMEOUT_TRANSFER: '超时自动转办',
    TIMEOUT_NO_TARGET: '超时自动处理无目标',
  };
  const HOOK_TYPE_LABEL_MAP: Record<string, string> = {
    OPERATION: '运维干预',
    TIMEOUT_AUTO: '超时自动处理',
    HOOK: '钩子/处理器',
    ALERT: '监控告警',
  };
  const TRIGGER_STATUS_MAP: Record<string, string> = {
    '0': '执行中',
    '1': '成功',
    '2': '失败待重试',
    '3': '彻底失败',
  };

  const loadMetrics = async () => {
    try {
      const res = await getMonitorMetrics();
      if (res) {
        metrics.value = {
          runningCount: res.runningCount ?? 0,
          runningOverdueCount: res.runningOverdueCount ?? 0,
          timeoutClosedCount: res.timeoutClosedCount ?? 0,
          timeoutCount: res.timeoutCount ?? 0,
          triggerErrorCount: res.triggerErrorCount ?? 0,
          triggerTotalCount: res.triggerTotalCount ?? 0,
          triggerSuccessCount: res.triggerSuccessCount ?? 0,
          triggerSuccessRate: res.triggerSuccessRate ?? 100,
          triggerDeadLetterCount: res.triggerDeadLetterCount ?? 0,
          completedCount: res.completedCount ?? 0,
          avgDurationMinutes: res.avgDurationMinutes ?? 0,
          autoPassCount: res.autoPassCount ?? 0,
          handledTaskCount: res.handledTaskCount ?? 0,
          autoPassRate: res.autoPassRate ?? 0,
        };
      }
    } catch (e) {
      console.warn('获取流程监控指标失败', e);
    }
  };

  const loadTrend = async () => {
    try {
      const res = await getMonitorTrend(7);
      trend.value = Array.isArray(res) ? res : [];
    } catch (e) {
      console.warn('获取流程趋势数据失败', e);
    }
  };

  const loadNodeDuration = async () => {
    nodeDurationLoading.value = true;
    try {
      const res = await getNodeDuration(nodeDurationDays.value);
      nodeDurationList.value = sortNodeDurations(Array.isArray(res) ? res : []);
    } catch (e) {
      console.warn('获取节点耗时分析失败', e);
      nodeDurationList.value = [];
    } finally {
      nodeDurationLoading.value = false;
    }
  };

  const openNodeDuration = async () => {
    nodeDurationVisible.value = true;
    await loadNodeDuration();
  };

  const openTraceChain = async (tid: string) => {
    if (!tid) return;
    traceId.value = tid;
    traceVisible.value = true;
    traceLoading.value = true;
    traceData.value = { auditLogs: [], triggerLogs: [], instanceIds: [], taskIds: [] };
    try {
      const res = await getTraceChain(tid);
      traceData.value = {
        auditLogs: res?.auditLogs || [],
        triggerLogs: res?.triggerLogs || [],
        instanceIds: res?.instanceIds || [],
        taskIds: res?.taskIds || [],
      };
    } catch (e) {
      console.warn('获取链路日志失败', e);
    } finally {
      traceLoading.value = false;
    }
  };

  const filterByMetric = async (key: string, states: number[]) => {
    if (activeMetricFilter.value === key) {
      activeMetricFilter.value = '';
      await getForm().setFieldsValue({ instanceState: undefined, timeoutFilter: undefined });
      reload();
      return;
    }
    activeMetricFilter.value = key;
    if (key === 'timeout') {
      // 超时口径与指标卡一致：已超时终止 + 审批中且已超过期望完成时间
      await getForm().setFieldsValue({ instanceState: undefined, timeoutFilter: '1' });
    } else {
      // 切换到“触发器异常”时清空状态条件，其他指标则按状态筛选
      await getForm().setFieldsValue({ instanceState: states.length > 0 ? states.map(String) : undefined, timeoutFilter: undefined });
    }
    reload();
  };

  const onViewDetail = (record) => {
    detailRecord.value = record;
    detailVisible.value = true;
  };

  const onViewVariables = async (record) => {
    const res = await getInstanceVariables(record.instanceId);
    variableJson.value = JSON.stringify(res || {}, null, 2);
    variableVisible.value = true;
  };

  const onViewAuditLogs = async (record) => {
    const res = await getMonitorAuditLogs(record.instanceId);
    auditLogs.value = (res || []).map((item: any) => ({
      ...item,
      diff: buildAuditDiff(item.beforeJson, item.afterJson)
    }));
    auditVisible.value = true;
  };

  const onUrge = async (record) => {
    try {
      await ElMessageBox.confirm(
        `将向「${record.processName || '该流程'}」当前全部待办人发送催办提醒，确认督办？`,
        '督办提醒',
        { confirmButtonText: bt('bpm.k1016'), cancelButtonText: bt('bpm.k0293'), type: 'warning' }
      );
      await urgeInstance(record.instanceId);
      ElMessage.success(bt('bpm.k0992'));
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onForceArchive = async (record) => {
    try {
      const { value: reason } = await ElMessageBox.prompt(
        bt('bpm.k0570'),
        '强制归档流程',
        {
          confirmButtonText: bt('bpm.k1012'),
          cancelButtonText: bt('bpm.k0293'),
          inputPlaceholder: '请输入归档原因（必填，将记入干预审计）',
          inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入归档原因'),
        }
      );
      await forceArchiveInstance(record.instanceId, reason.trim());
      ElMessage.success(bt('bpm.k0894'));
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onTerminate = async (record) => {
    try {
      const { value: reason } = await ElMessageBox.prompt(bt('bpm.k1247'), bt('bpm.k0572'), {
        confirmButtonText: bt('bpm.k1017'),
        cancelButtonText: bt('bpm.k0293'),
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入终止原因'),
      });
      await terminateInstance(record.instanceId, reason.trim());
      ElMessage.success(bt('bpm.k0895'));
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onResume = async (record) => {
    try {
      const { value: reason } = await ElMessageBox.prompt(bt('bpm.k1234'), bt('bpm.k0356'), {
        confirmButtonText: bt('bpm.k1010'),
        cancelButtonText: bt('bpm.k0293'),
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入唤醒原因'),
      });
      await resumeInstance(record.instanceId, reason.trim());
      ElMessage.success(bt('bpm.k0893'));
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onDestroy = async (record) => {
    try {
      const { value: opinion } = await ElMessageBox.prompt(bt('bpm.k0127'), bt('bpm.k0128'), {
        confirmButtonText: bt('bpm.k1006'),
        cancelButtonText: bt('bpm.k0293'),
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入作废原因'),
      });
      await destroyInstance({ instanceId: record.instanceId, opinion: opinion.trim() });
      ElMessage.success(bt('bpm.k0892'));
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onRemove = async (record) => {
    try {
      await ElMessageBox.confirm(`确认永久删除流程实例【${record.processName || record.instanceId}】吗？`, bt('bpm.k0231'), {
        type: 'warning',
      });
      await removeInstances([record.instanceId]);
      ElMessage.success(bt('bpm.k0226'));
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  /**
   * 成功回调
   */
  function handleSuccess() {
    reload();
    loadMetrics();
    loadTrend();
    loadNodeDuration();
  }

  const onMakeCopy = (record) => {
    itemInstanceId.value = record.instanceId
    makeCopyVisible.value = !makeCopyVisible.value
  }

  //转交审批
  const onDeliverTo = (record) => {
    if (!record.taskActorList || record.taskActorList.length === 0) {
      ElMessage.warning(bt('bpm.k0576'));
      return;
    }
    itemInstanceId.value = record.instanceId;
    itemTaskList.value = record.taskActorList;
    deliverToVisible.value = !deliverToVisible.value;
  }

    //任务跳转
  const onJumpTo = (record) => {
    itemTaskId.value = record.taskId?.length ? record.taskId[0] : ''
    itemInstanceId.value = record.instanceId
    rollbackVisible.value = !rollbackVisible.value
  }


  /**
   * 获取表格操作按钮配置
   * @param record 当前行数据
   * @returns 操作按钮配置数组
   */
  function getTableAction(record) {
    return [
      {
        label: bt('bpm.k1184'),
        onClick: onViewDetail.bind(null, record),
      },
      {
        label: bt('bpm.k0143'),
        onClick: onEdit.bind(null, record),
      },
      {
        label: bt('bpm.k1329'),
        ifShow: record.taskId?.length > 0,
        onClick: onDeliverTo.bind(null, record),
      },
      {
        label: bt('bpm.k1325'),
        ifShow: record.taskId?.length > 0,
        onClick: onJumpTo.bind(null, record),
      }
    ];
  }

  function handleMoreCommand(cmd: string, record: any) {
    if (cmd === 'cc') onMakeCopy(record);
    else if (cmd === 'variable') onViewVariables(record);
    else if (cmd === 'audit') onViewAuditLogs(record);
    else if (cmd === 'urge') onUrge(record);
    else if (cmd === 'forceArchive') onForceArchive(record);
    else if (cmd === 'terminate') onTerminate(record);
    else if (cmd === 'destroy') onDestroy(record);
    else if (cmd === 'resume') onResume(record);
    else if (cmd === 'remove') onRemove(record);
  }

  onMounted(async () => {
    restoreCache();
    loadMetrics();
    loadTrend();
    loadNodeDuration();
  })


</script>

<style lang="scss" scoped>
.process-monitor-page {
  .monitor-action-wrap {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    flex-wrap: nowrap;
  }
  .monitor-alert-banner {
    margin-bottom: 10px;
  }
  .monitor-metrics-strip {
    display: grid;
    grid-template-columns: repeat(5, minmax(0, 1fr));
    gap: 12px;
    margin-bottom: 12px;

    .metric-card {
      background: #fff;
      border: 1px solid #e5e7eb;
      border-radius: 10px;
      padding: 14px 16px;
      cursor: pointer;
      transition: all 0.2s ease;

      &:hover {
        border-color: #3b82f6;
        box-shadow: 0 4px 12px rgba(59, 130, 246, 0.08);
      }

      &.active {
        border-color: #2563eb;
        background: #eff6ff;
      }

      .metric-label {
        display: flex;
        align-items: center;
        gap: 4px;
        font-size: 13px;
        color: #6b7280;
        margin-bottom: 6px;
      }

      .metric-tip {
        color: #9ca3af;
        cursor: help;
        font-size: 14px;

        &:hover {
          color: #3b82f6;
        }
      }

      .metric-value {
        font-size: 24px;
        font-weight: 600;
        line-height: 1.2;

        &.primary { color: #2563eb; }
        &.warning { color: #d97706; }
        &.danger { color: #dc2626; }
        &.success { color: #059669; }

        .metric-unit {
          font-size: 13px;
          font-weight: 400;
          color: #6b7280;
        }
      }

      .metric-sub {
        font-size: 12px;
        color: #9ca3af;
        margin-top: 6px;
      }
    }
  }

  .monitor-insight-row {
    display: grid;
    grid-template-columns: 1.4fr 1fr;
    gap: 12px;
    margin-bottom: 12px;

    .insight-card {
      background: #fff;
      border: 1px solid #e5e7eb;
      border-radius: 10px;
      padding: 12px 16px;
      min-height: 150px;
    }

    .insight-header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-bottom: 10px;
    }

    .insight-title {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      font-size: 13px;
      font-weight: 600;
      color: #374151;
    }

    .trend-legend {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      font-size: 12px;
      color: #6b7280;

      .legend-dot {
        display: inline-block;
        width: 8px;
        height: 8px;
        border-radius: 2px;
        margin-left: 6px;

        &.started { background: #93c5fd; }
        &.completed { background: #34d399; }
      }
    }

    .trend-bars {
      display: flex;
      align-items: flex-end;
      gap: 8px;
      height: 100px;
      padding-top: 4px;

      .trend-col {
        flex: 1;
        display: flex;
        flex-direction: column;
        align-items: center;
        height: 100%;
      }

      .trend-bar-pair {
        flex: 1;
        display: flex;
        align-items: flex-end;
        gap: 3px;
        width: 100%;
        justify-content: center;
      }

      .trend-bar {
        width: 12px;
        border-radius: 3px 3px 0 0;
        min-height: 2px;
        transition: height 0.3s ease;

        &.started { background: #93c5fd; }
        &.completed { background: #34d399; }
      }

      .trend-date {
        font-size: 11px;
        color: #9ca3af;
        margin-top: 4px;
      }
    }

    .node-top-list {
      display: flex;
      flex-direction: column;
      gap: 8px;

      .node-top-item {
        display: flex;
        flex-direction: column;
        padding: 6px 10px;
        background: #f9fafb;
        border-radius: 6px;

        .node-top-name {
          font-size: 13px;
          font-weight: 500;
          color: #374151;
        }

        .node-top-meta {
          font-size: 12px;
          color: #6b7280;
          margin-top: 2px;
        }
      }
    }
  }
}

.json-preview-box {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 12px;
  max-height: 460px;
  overflow: auto;
  font-size: 12px;
  line-height: 1.5;
}

.audit-card {
  background: #f9fafb;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 10px 12px;

  .audit-header {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 10px;
    margin-bottom: 6px;
  }

  .audit-operator {
    font-size: 13px;
    color: #374151;
    font-weight: 500;
  }

  .audit-trace {
    margin-left: auto;
    font-size: 12px;
    color: #6b7280;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  }

  .audit-reason {
    font-size: 13px;
    color: #4b5563;
    margin-bottom: 6px;
  }

  .audit-diff {
    font-size: 12px;
    color: #6b7280;

    .diff-block pre {
      background: #fff;
      padding: 6px 8px;
      border-radius: 4px;
      overflow-x: auto;
      margin: 4px 0;
    }
  }
}

.node-duration-toolbar {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 10px;

  .node-duration-tip {
    font-size: 12px;
    color: #9ca3af;
  }
}

.trace-section-title {
  font-size: 13px;
  font-weight: 600;
  color: #374151;
  margin: 8px 0;
}

.trace-reason {
  font-size: 12px;
  color: #6b7280;
}
</style>
