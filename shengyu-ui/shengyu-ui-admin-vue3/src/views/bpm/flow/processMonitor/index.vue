<template>
  <div class="process-monitor-page">
    <!-- SLA & 健康度统计条 -->
    <div class="monitor-metrics-strip">
      <div class="metric-card" :class="{ active: activeMetricFilter === 'running' }" @click="filterByMetric('running', [0])">
        <div class="metric-label">运行中实例</div>
        <div class="metric-value primary">{{ metrics.runningCount }}</div>
        <div class="metric-sub">点击筛选审批中</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'timeout' }" @click="filterByMetric('timeout', [4])">
        <div class="metric-label">超时/逾期实例</div>
        <div class="metric-value warning">{{ metrics.timeoutCount }}</div>
        <div class="metric-sub">含超时结束与在途逾期</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'trigger' }" @click="filterByMetric('trigger', [])">
        <div class="metric-label">触发器异常/待重试</div>
        <div class="metric-value danger">{{ metrics.triggerErrorCount }}</div>
        <div class="metric-sub">需关注 Webhook / Bean 回调</div>
      </div>
      <div class="metric-card" :class="{ active: activeMetricFilter === 'completed' }" @click="filterByMetric('completed', [1])">
        <div class="metric-label">已办结 · 平均耗时</div>
        <div class="metric-value success">{{ metrics.completedCount }} <span class="metric-unit">/ {{ metrics.avgDurationMinutes }} 分钟</span></div>
        <div class="metric-sub">点击查看已通过实例</div>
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
          <span v-else>无</span>
        </template>
      </template>
      <!--操作栏-->
      <template #action="{ record }">
        <div class="monitor-action-wrap">
          <TableAction :actions="getTableAction(record)" />
          <el-dropdown trigger="click" @command="(cmd) => handleMoreCommand(cmd, record)">
            <el-button link type="primary" size="small">
              更多<el-icon class="el-icon--right"><ArrowDown /></el-icon>
            </el-button>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item command="cc">抄送</el-dropdown-item>
                <el-dropdown-item command="variable">流程变量</el-dropdown-item>
                <el-dropdown-item command="audit">干预审计</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" command="terminate" divided>终止</el-dropdown-item>
                <el-dropdown-item v-if="Number(record.instanceState) === 0" command="destroy">作废</el-dropdown-item>
                <el-dropdown-item v-if="[2, 3, 4, 5].includes(Number(record.instanceState))" command="resume" divided>唤醒</el-dropdown-item>
                <el-dropdown-item command="remove" divided style="color: #dc2626">删除</el-dropdown-item>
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
    <el-drawer v-model="detailVisible" title="流程实例详情" size="72%" destroy-on-close>
      <ApprovalDetailItem
        v-if="detailVisible && detailRecord"
        :instanceId="String(detailRecord.instanceId)"
        :taskId="String(detailRecord.taskId?.length ? detailRecord.taskId[0] : '')"
        :instanceState="String(detailRecord.instanceState ?? '')"
      />
    </el-drawer>

    <!-- 流程变量查看弹窗 -->
    <el-dialog v-model="variableVisible" title="流程运行变量（Runtime Variables）" width="680px" destroy-on-close>
      <pre class="json-preview-box">{{ variableJson }}</pre>
    </el-dialog>

    <!-- 运维干预审计日志弹窗 -->
    <el-dialog v-model="auditVisible" title="运维干预审计日志" width="760px" destroy-on-close>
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
              <span class="audit-operator">操作人：{{ item.operatorName || item.operatorId || '系统' }}</span>
            </div>
            <div v-if="item.reason" class="audit-reason">原因：{{ item.reason }}</div>
            <details v-if="item.beforeJson || item.afterJson" class="audit-diff">
              <summary>查看变更快照</summary>
              <div v-if="item.beforeJson" class="diff-block"><strong>变更前：</strong><pre>{{ item.beforeJson }}</pre></div>
              <div v-if="item.afterJson" class="diff-block"><strong>变更后：</strong><pre>{{ item.afterJson }}</pre></div>
            </details>
          </div>
        </el-timeline-item>
      </el-timeline>
      <el-empty v-else description="暂无运维干预审计记录" />
    </el-dialog>
  </div>
</template>

<script lang="ts" name="processMonitor" setup>
  import { BasicTable, TableAction } from '@/components/BpmTable';
  import { useModal } from '@/components/Modal';
  import { useListPage } from '@/hooks/system/useListPage';
  import { searchFormSchema, columnsList } from './data';
  import { getDictItems } from '@/api/common/api';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import { ArrowDown } from '@element-plus/icons-vue';
  import {
    list,
    getMonitorMetrics,
    getMonitorAuditLogs,
    getInstanceVariables,
    terminateInstance,
    resumeInstance,
    destroyInstance,
    removeInstances,
  } from './api';
  import { useListCacheStore } from '@/store/modules/listCache';
  import { useListCache } from '@/hooks/system/useListCache';
  import { onMounted, ref } from 'vue';
  import useTaskProcessStore from '@/store/modules/taskProcess';
  import ProcessEditorModal from './processEditorModal.vue'
  import makeCopyDialog from '@/views/bpm/approve/components/makeCopyDialog.vue';
  import DeliverToReviewDialog from '@/views/bpm/approve/components/deliverToReviewDialog.vue';
  import JumpApproveDialog from './jumpApproveDialog.vue'
  import ApprovalDetailItem from '@/views/bpm/approve/components/approvalDetailItem.vue';
  const listCacheStore = useListCacheStore();
  const taskProcessInfo = useTaskProcessStore();

  const dictList:any = []
  const makeCopyVisible = ref(false)
  const deliverToVisible = ref(false)
  const rollbackVisible = ref(false)
  const itemInstanceId = ref()
  const itemTaskList = ref([])//未操作者list
  const itemTaskId = ref('')
  //注册model
  const [registerModal, { openModal }] = useModal();

  //注册table数据
  const { tableContext } = useListPage({
    tableProps: {
      title: '流程监控',
      api: list,
      showTableSetting: false,
      beforeFetch: (params) => {
        const { processName, currentNodeName, instanceId, instanceState, businessData, pageNo, pageSize } = params;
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
        // queryParam.data.completed = completed
        queryParam.data.instanceState = instanceState ? instanceState.split(',') : []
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
    '-1': '暂存待审',
    '0': '审批中',
    '1': '已通过',
    '2': '已拒绝',
    '3': '已撤销',
    '4': '已终止',
    '5': '已作废',
  }
  const handleState = (state) => {
    const key = String(state ?? '');
    if (dictList.value && dictList.value.length > 0) {
      return dictList.value.find((e) => String(e.value) === key)?.title || INSTANCE_STATE_MAP[key] || key;
    }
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
    timeoutCount: 0,
    triggerErrorCount: 0,
    completedCount: 0,
    avgDurationMinutes: 0,
  });
  const activeMetricFilter = ref('');
  const detailVisible = ref(false);
  const detailRecord = ref<any>(null);
  const variableVisible = ref(false);
  const variableJson = ref('');
  const auditVisible = ref(false);
  const auditLogs = ref<any[]>([]);
  const ACTION_LABEL_MAP: Record<string, string> = {
    MONITOR_EDIT_FORM: '修改表单数据',
    MONITOR_EDIT_MODEL: '修改流程模型',
    MONITOR_JUMP: '强制跳转节点',
    MONITOR_TRANSFER: '运维转交任务',
    MONITOR_TERMINATE: '强制终止实例',
    MONITOR_RESUME: '唤醒恢复实例',
    MONITOR_DESTROY: '作废实例',
    MONITOR_REMOVE: '删除实例',
    MONITOR_CC: '运维抄送',
  };

  const loadMetrics = async () => {
    try {
      const res = await getMonitorMetrics();
      if (res) {
        metrics.value = {
          runningCount: res.runningCount ?? 0,
          timeoutCount: res.timeoutCount ?? 0,
          triggerErrorCount: res.triggerErrorCount ?? 0,
          completedCount: res.completedCount ?? 0,
          avgDurationMinutes: res.avgDurationMinutes ?? 0,
        };
      }
    } catch (e) {
      console.warn('获取流程监控指标失败', e);
    }
  };

  const filterByMetric = async (key: string, states: number[]) => {
    if (activeMetricFilter.value === key) {
      activeMetricFilter.value = '';
      await getForm().setFieldsValue({ instanceState: undefined });
      reload();
      return;
    }
    activeMetricFilter.value = key;
    if (states.length > 0) {
      await getForm().setFieldsValue({ instanceState: states });
      reload();
    } else {
      reload();
    }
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
    auditLogs.value = res || [];
    auditVisible.value = true;
  };

  const onTerminate = async (record) => {
    try {
      const { value: reason } = await ElMessageBox.prompt('请输入终止该流程实例的原因', '强制终止流程', {
        confirmButtonText: '确认终止',
        cancelButtonText: '取消',
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入终止原因'),
      });
      await terminateInstance(record.instanceId, reason.trim());
      ElMessage.success('流程实例已终止');
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onResume = async (record) => {
    try {
      const { value: reason } = await ElMessageBox.prompt('请输入唤醒恢复该流程实例的原因', '唤醒流程实例', {
        confirmButtonText: '确认唤醒',
        cancelButtonText: '取消',
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入唤醒原因'),
      });
      await resumeInstance(record.instanceId, reason.trim());
      ElMessage.success('流程实例已唤醒');
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onDestroy = async (record) => {
    try {
      const { value: opinion } = await ElMessageBox.prompt('作废后流程不可再流转，请输入作废原因', '作废流程实例', {
        confirmButtonText: '确认作废',
        cancelButtonText: '取消',
        inputValidator: (val) => (val && val.trim().length > 0 ? true : '请输入作废原因'),
      });
      await destroyInstance({ instanceId: record.instanceId, opinion: opinion.trim() });
      ElMessage.success('流程实例已作废');
      handleSuccess();
    } catch (e) {
      if (e !== 'cancel') console.error(e);
    }
  };

  const onRemove = async (record) => {
    try {
      await ElMessageBox.confirm(`确认永久删除流程实例【${record.processName || record.instanceId}】吗？`, '删除确认', {
        type: 'warning',
      });
      await removeInstances([record.instanceId]);
      ElMessage.success('删除成功');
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
  }

  const onMakeCopy = (record) => {
    itemInstanceId.value = record.instanceId
    makeCopyVisible.value = !makeCopyVisible.value
  }

  //转交审批
  const onDeliverTo = (record) => {
    if (!record.taskActorList || record.taskActorList.length === 0) {
      ElMessage.warning('当前实例暂无可转交的活动任务');
      return;
    }
    itemInstanceId.value = record.instanceId;
    itemTaskList.value = record.taskActorList;
    deliverToVisible.value = !deliverToVisible.value;
  }

    //任务跳转
  const onJumpTo = (record) => {
    itemTaskId.value = record.taskId.length > 0 ? record.taskId[0] : ''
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
        label: '详情',
        onClick: onViewDetail.bind(null, record),
      },
      {
        label: '修改',
        onClick: onEdit.bind(null, record),
      },
      {
        label: '转交',
        ifShow: record.taskId?.length > 0,
        onClick: onDeliverTo.bind(null, record),
      },
      {
        label: '跳转',
        ifShow: record.taskId?.length > 0,
        onClick: onJumpTo.bind(null, record),
      }
    ];
  }

  function handleMoreCommand(cmd: string, record: any) {
    if (cmd === 'cc') onMakeCopy(record);
    else if (cmd === 'variable') onViewVariables(record);
    else if (cmd === 'audit') onViewAuditLogs(record);
    else if (cmd === 'terminate') onTerminate(record);
    else if (cmd === 'destroy') onDestroy(record);
    else if (cmd === 'resume') onResume(record);
    else if (cmd === 'remove') onRemove(record);
  }

  onMounted(async () => {
    restoreCache();
    loadMetrics();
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
  .monitor-metrics-strip {
    display: grid;
    grid-template-columns: repeat(4, minmax(0, 1fr));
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
        font-size: 13px;
        color: #6b7280;
        margin-bottom: 6px;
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
    gap: 10px;
    margin-bottom: 6px;
  }

  .audit-operator {
    font-size: 13px;
    color: #374151;
    font-weight: 500;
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
</style>
