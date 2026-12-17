<template>
  <div class="flow-detail-content">
    <div class="flow-detail-container">
      <!-- 值为空 -->
      <div v-if="!currentDataDetail?.instanceId" class="flow-empty-detail-box">
        <el-empty description="暂无数据" />
      </div>

      <!-- 值不为空 -->
      <template v-if="currentDataDetail?.instanceId">
        <!-- 1、头部信息 -->
        <div class="flow-status-stamp">
          <div class="flow-stamp-container">
            <FlowStatusStamp :status="currentDataDetail?.instanceState" />
          </div>
        </div>
        <div class="flow-header-box">
          <div class="flow-no">编号：{{ currentDataDetail?.instanceId }}</div>
          <div class="action-area">
            <div class="action-item" @click="openPrintModal">
              <el-tooltip effect="dark" content="打印" placement="bottom">
                <el-icon :style="{ color: 'var(--el-color-primary)' }" :size="16"><Printer /> </el-icon>
              </el-tooltip>
            </div>
          </div>
        </div>
        <!-- 2、内容体 -->
        <div class="flow-detail-box">
          <!--头部-->
          <div class="header-box">
            <div class="summary-info">
              <div class="title">{{ currentDataDetail?.processName }}</div>
              <FlowStatusTag :status="currentDataDetail?.instanceState" />
            </div>
            <div class="initiator-info">
              <FlowNodeAvatar :name="currentDataDetail?.createBy" />
              <div class="begin-time">{{ formatBeginTime(currentDataDetail?.createTime) }} 提交</div>
            </div>
          </div>
          <!-- 父子流程关联穿透条 -->
          <div
            v-if="currentDataDetail?.parentInstanceId || (currentDataDetail?.subInstances && currentDataDetail.subInstances.length)"
            class="mb-3 flex flex-wrap items-center gap-2 rounded-lg border border-indigo-100 bg-indigo-50/60 px-3 py-2 text-[13px]"
          >
            <template v-if="currentDataDetail?.parentInstanceId">
              <span class="text-slate-600">来自主流程：</span>
              <el-link type="primary" :underline="false" @click="openLinkedInstance(currentDataDetail.parentInstanceId, currentDataDetail.parentProcessName)">
                {{ currentDataDetail.parentProcessName || `流程 #${currentDataDetail.parentInstanceId}` }}（查看主流程）
              </el-link>
            </template>
            <template v-if="currentDataDetail?.subInstances && currentDataDetail.subInstances.length">
              <span class="text-slate-600">关联子流程：</span>
              <el-tag
                v-for="sub in currentDataDetail.subInstances"
                :key="sub.instanceId"
                class="cursor-pointer"
                size="small"
                :type="sub.instanceState === 1 ? 'success' : sub.instanceState === 0 ? 'warning' : 'info'"
                @click="openLinkedInstance(sub.instanceId, sub.processName, sub.processId)"
              >
                {{ sub.processName }}（点击穿透查看）
              </el-tag>
            </template>
          </div>
          <el-tabs v-model="tabName">
            <el-tab-pane v-for="v of tabList" :key="v.value" :label="v.label" :name="v.value" />
          </el-tabs>

          <!-- 审批信息 -->
          <div v-show="tabName === 'ApprovalInfo'" class="scroll-wrap">
            <!-- 系统表单-->
            <template v-if="currentDataDetail?.processType === 'business' && currentObj?.formTemplate.type === 1">
              <component :is="dyVueComponent" ref="dyVueComponentRef" @form-valid="openComment('consentOrRefuseVisible', 'agree')"/>
            </template>
            <!-- 表单设计 -->
            <template v-else>
              <div v-loading="validateForm.loading" class="form-wrap self-Everright-formEditor">
                <er-form-preview v-show="validateForm.rule.length" ref="EReditorRef" :file-upload-u-r-i="uploadFileApi" :is-show-complete-button="false" />
                <LeNoData v-if="!validateForm.rule.length" message="表单无数据" />
              </div>
            </template>
            <!-- 当前节点附加子表单 -->
            <div
              v-if="showNodeSubForm"
              class="mt-4 rounded-xl border border-slate-200 bg-white p-4"
            >
              <div class="mb-3 flex items-center justify-between border-b border-slate-100 pb-2">
                <span class="text-[14px] font-semibold text-slate-800">节点补充表单：{{ subFormMeta.name }}</span>
                <el-tag size="small" type="primary" effect="light">当前节点填报</el-tag>
              </div>
              <er-form-preview ref="ERSubFormRef" :file-upload-u-r-i="uploadFileApi" :is-show-complete-button="false" />
            </div>
          </div>
          <!-- 流程图 -->
          <div v-show="tabName === 'FlowChart'" class="scroll-wrap">
            <div class="tags-desc">
              <!--0: 已执行  1正在执行-->
              <el-tag style="margin-left: 4px" type="success" size="small">已执行</el-tag>
              <el-tag style="margin-left: 4px" type="warning" size="small">执行中</el-tag>
              <el-tag style="margin-left: 4px" type="info" size="small">未执行</el-tag>
            </div>
            <ScWorkflow style="overflow-x: auto" :model-value="modelContentConfig" :process-form="localProcessForm" disabled />
          </div>
          <!-- 审批记录 -->
          <div v-show="tabName === 'ApprovalRecord'" class="scroll-wrap">
            <VerticalStep
              v-if="activeData.length > 0"
              :busInstId="currentDataDetail.instanceId"
              :steps="activeData"
              :title="(currentDataDetail?.processName || '流程') + '审批'"
              :showGoProcessDetails="false"
            />
            <el-empty v-else description="暂无审批记录" style="margin: 40px 0" />
          </div>
          <!-- 触发器审计日志 -->
          <div v-show="tabName === 'TriggerLogs'" class="scroll-wrap">
            <el-table :data="triggerLogs" border size="small" style="width: 100%">
              <el-table-column prop="nodeName" label="触发节点" min-width="120" />
              <el-table-column prop="actionCode" label="动作编码" width="120" />
              <el-table-column label="执行状态" width="110">
                <template #default="{ row }">
                  <el-tag v-if="row.execStatus === 1" type="success" size="small">成功</el-tag>
                  <el-tag v-else-if="row.execStatus === 2" type="warning" size="small">失败待重试</el-tag>
                  <el-tag v-else-if="row.execStatus === 3" type="danger" size="small">彻底失败</el-tag>
                  <el-tag v-else type="info" size="small">执行中</el-tag>
                </template>
              </el-table-column>
              <el-table-column prop="retryCount" label="重试次数" width="80" align="center" />
              <el-table-column prop="durationMs" label="耗时(ms)" width="85" align="center" />
              <el-table-column prop="requestUrl" label="请求目标" min-width="160" show-overflow-tooltip />
              <el-table-column label="响应 / 异常摘要" min-width="180" show-overflow-tooltip>
                <template #default="{ row }">
                  <span v-if="row.errorMsg" class="text-red-500">{{ row.errorMsg }}</span>
                  <span v-else>{{ row.responseStatus ? `[${row.responseStatus}] ` : '' }}{{ row.responseBody || '-' }}</span>
                </template>
              </el-table-column>
              <el-table-column label="操作" width="100" fixed="right">
                <template #default="{ row }">
                  <el-button
                    v-if="row.execStatus === 2 || row.execStatus === 3"
                    link
                    type="primary"
                    size="small"
                    :loading="retryingLogId === row.id"
                    @click="handleRetryTrigger(row)"
                  >
                    一键重试
                  </el-button>
                  <span v-else class="text-slate-400">-</span>
                </template>
              </el-table-column>
            </el-table>
          </div>
        </div>

        <!-- 3、底部操作按钮  审批拒绝 强制终止不展示操作按钮-->
        <!--
            1、已审批的任务不显示操作按钮
            2、我的申请显示撤回按钮
            3、认领任务显示认领按钮
            4、我收到的任务显示评论
            -->
        <div class="flow-actions">
          <el-button
            v-if="Number(currentDataDetail?.instanceState) === 0 && (currentTaskType === 'myApplication' || currentDataDetail?.allowReclaim)"
            :icon="Bell"
            @click="openUrgeModal"
            >催办</el-button
          >
          <el-button :icon="ChatLineSquare" @click="openComment('reviewVisible', 'review')">评论</el-button>
          <el-button v-if="currentDataDetail.allowRefuse || currentDataDetail.allowRejection" :icon="Check" type="primary" @click="handleFormValid"
            >同意</el-button
          >
          <el-button
            :icon="Check"
            v-if="currentDataDetail.allowReSubmit"
            :loading="resubmitLoading"
            type="primary"
            @click="handleFormValid('launch')"
            >重新提交</el-button
          >
          <el-button
            v-if="currentDataDetail.allowRefuse"
            :icon="Close"
            type="danger"
            @click="openComment('consentOrRefuseVisible', 'refuse')"
            >拒绝</el-button
          >
          <el-button
            v-if="!!currentDataDetail.reclaimTaskId"
            :icon="Close"
            type="danger"
            @click="openComment('TakeBack', 'back')"
            >收回</el-button
          >
          <el-button
            v-if="currentDataDetail.allowRejection"
            :icon="Close"
            type="danger"
            @click="openComment('consentOrRefuseVisible', 'reject')"
            >驳回</el-button
          >
          <el-button
            v-if="currentDataDetail.allowReclaim"
            :icon="Close"
            type="danger"
            @click="openComment('reviewVisible', 'revoke')"
            >撤回</el-button
          >
          <el-popconfirm title="确认删除该流程吗？" @confirm="onDeleteFLow" v-if="currentDataDetail.allowDelete">
            <template #reference>
              <el-button :icon="Close" type="danger">删除</el-button>
            </template>
          </el-popconfirm>
          
            <!-- <el-button v-if="currentTaskType === 'pendingClaim'" :icon="Close" @click="claimTaskEv">认领</el-button> -->

            <template v-if="currentDataDetail?.instanceState === -1">
              <el-button :icon="Check" type="primary" @click="handleFormValid('launch')">发起审批</el-button>
              <el-button type="danger" icon="Delete" @click="handleDelete">删除</el-button>
            </template>

            <el-dropdown
              v-if="currentDataDetail.allowCc || currentDataDetail.allowRollback || currentDataDetail.allowAppendNode || currentDataDetail.allowCc"
              style="margin-left: 12px"
            >
              <el-button :icon="More">更多</el-button>
              <template #dropdown>
                <el-dropdown-menu>
                  <el-dropdown-item v-if="currentDataDetail.allowCc" @click="openComment('makeCopyVisible', 'makeCopy')">
                    <el-icon><DArrowLeft /></el-icon>
                    抄送
                  </el-dropdown-item>
                  <el-dropdown-item v-if="currentDataDetail.allowTransfer" @click="openComment('deliverToReviewVisible')">
                    <el-icon><DArrowLeft /></el-icon>
                    转交
                  </el-dropdown-item>
                  <!-- <el-dropdown-item @click="openComment('rollbackVisible')">
                    <el-icon><Switch /></el-icon>
                    回退
                  </el-dropdown-item>
                  <el-dropdown-item v-if="currentDataDetail.allowAppendNode" @click="openComment('addSignVisible')">
                    <el-icon><Plus /></el-icon>
                    加签
                  </el-dropdown-item> -->
                  <!-- <el-dropdown-item v-if="false" @click="openComment('loseSignVisible')">
                    <el-icon><Minus /></el-icon>
                    减签
                  </el-dropdown-item> -->
                </el-dropdown-menu>
              </template>
            </el-dropdown>
        </div>
      </template>
    </div>

    <!-- 评论弹窗-->
    <review-dialog
      v-if="reviewVisible"
      v-model="reviewVisible"
      :instance-id="currentDataDetail?.instanceId"
      :task-id="currentDataDetail?.taskId"
      :current-type="currentType"
      @success-cb="closeDetailEv"
    />

    <!-- 加签弹窗 -->
    <add-sign-dialog v-if="addSignVisible" v-model="addSignVisible" :task-id="currentDataDetail?.taskId" @success-cb="closeDetailEv"/>

    <!-- 同意或拒绝弹窗 -->
    <consent-or-refuse-dialog
      v-if="consentOrRefuseVisible"
      v-model="consentOrRefuseVisible"
      :task-id="currentDataDetail?.taskId"
      :instance-id="currentDataDetail?.instanceId"
      :current-type="currentType"
      :low-save="agreeRejectSaveType"
      :form-data="currentFormData"
      :reject-strategy="currentDataDetail?.rejectStrategy"
      :reject-start="currentDataDetail?.rejectStart"
      @success-cb="closeDetailEv"
    />

    <!-- 转交审批弹窗 -->
    <deliver-to-review-dialog
      v-if="deliverToReviewVisible"
      v-model="deliverToReviewVisible"
      :task-id="currentDataDetail?.taskId"
      @success-cb="closeDetailEv"
    />
    <!--收回弹窗-->
    <TakeBackModal v-if="takeBackVisible" v-model="takeBackVisible" :instanceId="currentDataDetail.instanceId" :task-id="currentDataDetail.reclaimTaskId" @success-cb="closeDetailEv"/>

    <!-- 减签弹窗 -->
    <lose-sign-dialog v-if="loseSignVisible" v-model="loseSignVisible" :task-id="currentDataDetail?.taskId" @success-cb="closeDetailEv"/>

    <!-- 回退弹窗 -->
    <rollback-dialog v-if="rollbackVisible" v-model="rollbackVisible" :task-id="currentDataDetail?.taskId" @success-cb="closeDetailEv"/>

    <!-- 查看子流程表单 -->
    <ViewProcessDialog v-if="processInfo.visible" v-model="processInfo.visible" :process-info="processInfo" />

    <!-- 打印审批流 -->
    <printer-dialog v-if="printerVisible" v-model="printerVisible" :current-task-row="currentDataDetail" :opts="printOpts" :steps="activeData"/>

    <!-- 允许抄送 -->
    <make-copy-dialog v-if="makeCopyVisible" :instanceId="currentDataDetail.instanceId" v-model="makeCopyVisible" :task-id="currentDataDetail?.taskId" @success-cb="closeDetailEv"/>

    <!--审批记录-->
    <ApprovedRecordDrawer ref="approvedRecordDrawerRef" :activeData="activeData" />

    <div class="float-right" @click="handleMouseEnter" v-if="currentDataDetail?.processType === 'business' && currentObj?.formTemplate.type === 1">审批记录</div>
  </div>
</template>

<script setup lang="ts">
  import useTaskProcessStore from '@/store/modules/taskProcess';
  import { computed, ref, nextTick, watch, markRaw, defineAsyncComponent, provide, onMounted } from 'vue';
  import FlowStatusStamp from '@/components/flowComponents/Flow/FlowStatusStamp.vue';
  import FlowStatusTag from '@/components/flowComponents/Flow/FlowStatusTag.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import FlowTypeDot from '@/components/flowComponents/Flow/FlowTypeDot.vue';
  import ApprovedRecordDrawer from '@/views/bpm/approve/components/approvedRecordDrawer.vue';
  import VerticalStep from '@/views/bpm/components/verticalStep.vue';
  import { ChatLineSquare, Check, Close, Switch, DArrowLeft, Plus, Minus, More, Printer, Bell } from '@element-plus/icons-vue';
  import { processTaskApprovalInfo, processClaimTaskApi, progressUrgeApi } from '@/api/bpm/processTask';
  import { processInstanceRemoveApi } from '@/api/bpm/processInstance';
  import { formatTimestamp } from '@/utils/datetime';
  import ReviewDialog from './reviewDialog.vue';
  import AddSignDialog from './addSignDialog.vue';
  import ConsentOrRefuseDialog from './consentOrRefuseDialog.vue';
  import DeliverToReviewDialog from './deliverToReviewDialog.vue';
  import LoseSignDialog from './loseSignDialog.vue';
  import RollbackDialog from './rollbackDialog.vue';
  import makeCopyDialog from './makeCopyDialog.vue';
  import ViewProcessDialog from './ViewProcessDialog.vue';
  import TakeBackModal from './takeBackModal.vue'
  import PrinterDialog from './printer.vue';
  import { storeToRefs } from 'pinia';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import LeNoData from '@/components/flowComponents/NoData.vue';
  import ScWorkflow from '@/components/flowComponents/scWorkflow/index.vue';
  const modules = import.meta.glob('@/views/**/*.vue');
  import { getUploadUrl } from '@/utils/upload';
  import formTemplateApi from '@/api/bpm/formtemplate';
  import { getTriggerLogsApi, retryTriggerLogApi } from '@/api/bpm/process';
  const uploadFileApi = ref(getUploadUrl());
  const triggerLogs = ref<any[]>([]);
  const retryingLogId = ref<any>(null);
  const loadTriggerLogs = async () => {
    if (!instanceId.value) return;
    try {
      const res = await getTriggerLogsApi(instanceId.value);
      triggerLogs.value = Array.isArray(res) ? res : [];
    } catch {
      triggerLogs.value = [];
    }
  };
  const handleRetryTrigger = async (row: any) => {
    retryingLogId.value = row.id;
    try {
      const ok = await retryTriggerLogApi(row.id);
      if (ok) {
        ElMessage.success('补偿重试成功');
      } else {
        ElMessage.warning('重试仍未成功，请查看最新异常摘要');
      }
      await loadTriggerLogs();
    } finally {
      retryingLogId.value = null;
    }
  };
  const ERSubFormRef = ref();
  const subFormMeta = ref<{ id: string; name: string; structure: any }>({ id: '', name: '', structure: null });
  const showNodeSubForm = computed(() => {
    const canAct = Boolean(currentDataDetail.value?.allowRefuse || currentDataDetail.value?.allowRejection);
    return Boolean(subFormMeta.value.id && subFormMeta.value.structure && canAct);
  });
  const openLinkedInstance = (instanceId: any, name?: string, id?: any) => {
    processInfo.value = {
      name: name || `流程 #${instanceId}`,
      id: id || '',
      instanceId,
      visible: true,
    };
  };
  import { package_modelContentConfig, generatePrintTableData, createPrintTableHTML, printWithIframe } from './config.ts';
  import { processConsentTaskApi } from '@/api/bpm/processTask';
  import { useRoute } from 'vue-router';
  import { useRouter } from 'vue-router';
  import { processTaskPageAllFlowApi,deleteFlow } from '@/api/bpm/processTask';
  import { convertToChinese } from '@/utils/common/compUtils'
  import html2pdf from 'html2pdf.js';

  
  const router = useRouter();
  const route = useRoute();
  const props = defineProps({
    /**
     * pendingApproval 待审批
     * myApplication 我的申请
     * myReceived 我收到的
     * pendingClaim 认领任务
     * approved 已审批
     */
    currentTaskType: {
      type: String,
      default: '',
    },
    instanceId: {
        type: String,
        default: '',
    },
    taskId: {
        type: String,
        default: '',
    },
    instanceState: {
        type: String,
        default: '',
    }
  });
  const tabName = ref('ApprovalInfo');
  const approvedRecordDrawerRef = ref();
  const tabList = computed(() => {
    const list = [
      {
        label: '审批信息',
        value: 'ApprovalInfo',
      },
      {
        label: '流程图',
        value: 'FlowChart',
      },
      {
        label: `审批记录 (${activeData.value.length})`,
        value: 'ApprovalRecord',
      },
    ];
    if (triggerLogs.value.length > 0) {
      list.push({
        label: `触发器日志 (${triggerLogs.value.length})`,
        value: 'TriggerLogs',
      });
    }
    /*// 待审批 去掉流程图 todo?
    if (props.currentTaskType === 'pendingApproval') {
    	list.splice(1, 1)
    }*/
    return list;
  });
  // store值
//   const taskProcessInfo = useTaskProcessStore();

  // const flowStore = useFlowStore()
//   const { currentTaskRow } = storeToRefs(taskProcessInfo);

  // 各种操作弹窗显示隐藏 start
  const reviewVisible = ref(false);
  const addSignVisible = ref(false);
  const consentOrRefuseVisible = ref(false);
  const deliverToReviewVisible = ref(false);
  const takeBackVisible = ref(false)
  const loseSignVisible = ref(false);
  const rollbackVisible = ref(false);
  const printerVisible = ref(false);
  const printOpts = ref({});
  const currentDataDetail = ref<any>({});
  const allowReject = ref(false);
  const allowRevocation = ref(false);
  const makeCopyVisible = ref(false);

  // 各种操作弹窗显示隐藏 end
  const activeData = ref([]);
  const currentType = ref(null);
  const currentFormData = ref({});
  // 当前form 表单数据字符串
  let cur_processForm_str = '';
  let cur_formStructure = {};
  let cur_formData = {};

  // 打印方法
  const openPrintModal = () => {
    printOpts.value = {
      formStructure: cur_formStructure || { fields: [], list: [] },
      formData: cur_formData || {},
    };
    printerVisible.value = true;
  };


  const EReditorRef = ref();
  // window.EReditorRef = EReditorRef
  const taskId = computed(() => {
    return props.taskId;
  });
  const instanceId = computed(() => {
    return props.instanceId;
  });
  const instanceState = computed(() => {
    return props.instanceState;
  });
  const validateForm = ref({
    rule: [],
    loading: false,
  });
  const localProcessForm = ref({});
  // 允许转交
  const allowTransfer = ref(true);
  // 允许加减签
  const allowAppendNode = ref(true);
  // 允许回退
  const allowRollback = ref(true);
  // 允许抄送
  const allowCc = ref(true);
  const modelContentConfig = ref({});

  // 系统表单
  const dyVueComponent = ref(undefined);
  const dyVueComponentRef = ref();
  const currentObj = ref();
  const agreeRejectSaveType = ref();
  const dyVueForm = ref({});
  const resubmit = ref(false);
  const resubmitLoading = ref(false)
  provide('dyVueForm', dyVueForm); // 这里主要是存放动态的form的属性值

  /**
   * 1、校验表单
   *  1.1 type=1 校验系统表单
   *  1.2 type=0 校验表单设计
   * 2、提交API
   */
  const handleFormValid = async (item) => {
    try {
      if (item == 'launch') {
        resubmitLoading.value = true
        resubmit.value = true;
        let formDataC = await dyVueComponentRef.value.validateForm(true);
        let formData = { formData: formDataC };

        await processConsentTaskApi({ resubmit: true, taskId: currentDataDetail.value?.taskId, processForm: JSON.stringify(formData) });
        closeDetailEv();
        resubmit.value = false;
      } else {
        const { processType } = currentDataDetail.value;
        const flag = processType === 'business' && currentObj.value.formTemplate.type === 1; // 系统表单
        if (flag) {
          await dyVueComponentRef.value.validateForm();
        } else {
          agreeRejectSaveType.value = item ? item : '';
          validateDesignForm();
        }
      }
    } catch (error) {
      console.log('error', error);

      return;
    } finally {
      resubmitLoading.value = false
    }
  };

  const handleMouseEnter = () => {
    approvedRecordDrawerRef.value.onOpen();
  };

  // 校验表单设计
  const validateDesignForm = () => {
    const form = EReditorRef.value.getSelfFormRef();
    form.validate((valid) => {
      if (!valid) return false;
      if (showNodeSubForm.value && ERSubFormRef.value?.getSelfFormRef) {
        const subForm = ERSubFormRef.value.getSelfFormRef();
        subForm.validate((subValid) => {
          if (!subValid) return false;
          openComment('consentOrRefuseVisible', 'agree');
        });
        return;
      }
      openComment('consentOrRefuseVisible', 'agree');
    });
  };

  /**
   * 详情按钮各个操作弹窗
   * @param visibleType 评论 拒绝 同意等
   */
  /**
   * 打开不同类型的评论弹窗
   * @param {string} visibleType - 弹窗类型，如 'reviewVisible', 'addSignVisible' 等
   * @param {string} item - 操作类型，如 'review', 'agree', 'reject' 等
   */
  const openComment = async (visibleType, item) => {
    if (resubmit.value) {
      return false;
    }
    // 根据不同的弹窗类型执行不同的逻辑
    switch (visibleType) {
      case 'TakeBack':
        //收回弹窗
      takeBackVisible.value = !takeBackVisible.value
        break;
      // 打开评论弹窗
      case 'reviewVisible':
        // 设置当前操作类型
        currentType.value = item;
        // 切换评论弹窗的显示状态
        reviewVisible.value = !reviewVisible.value;
        break;
      // 打开加签弹窗
      case 'addSignVisible':
        // 切换加签弹窗的显示状态
        addSignVisible.value = !addSignVisible.value;
        break;
      // 打开同意或拒绝弹窗
      case 'consentOrRefuseVisible':
        // 清空当前表单数据
        currentFormData.value = {};
        // 如果操作类型为同意
        if (item === 'agree') {
          // 获取当前任务行的流程类型
          const { processType } = currentDataDetail.value;
          // 判断是否为系统表单
          const flag = processType === 'business' && currentObj.value.formTemplate.type === 1;
          // 根据是否为系统表单获取不同的表单数据
          const formData = flag ? await dyVueComponentRef.value.getComponentData() : EReditorRef.value.getData();
          // getComponentData    validateForm

          if (flag) {
            // 系统表单情况下，构建保存数据对象
            const saveData = {
              // 这里要调整真实的URL
              formStructure: currentObj.value.formTemplate.pcUrl,
              formData,
            };
            // 设置当前表单数据
            currentFormData.value = { processForm: JSON.stringify(saveData) };
          } else {
            // 非系统表单情况下，解析当前流程表单字符串
            let processForm = JSON.parse(cur_processForm_str);
            // 更新表单数据
            processForm = { ...processForm, formData };
            // 设置当前表单数据
            currentFormData.value = { processForm: JSON.stringify(processForm) };
          }
          // 构建包含实例ID和表单数据的对象
          const t = {
            instanceId: currentDataDetail.value?.instanceId,
            args: formData,
          };
          if (showNodeSubForm.value && ERSubFormRef.value?.getData) {
            const subFormData = ERSubFormRef.value.getData();
            currentFormData.value.nodeSubFormData = JSON.stringify({
              templateId: subFormMeta.value.id,
              templateName: subFormMeta.value.name,
              formStructure: subFormMeta.value.structure,
              formData: subFormData,
            });
          }
        }
        // 设置当前操作类型
        currentType.value = item;
        // 切换同意或拒绝弹窗的显示状态
        consentOrRefuseVisible.value = !consentOrRefuseVisible.value;
        break;
      // 打开转交审批弹窗
      case 'deliverToReviewVisible':
        // 切换转交审批弹窗的显示状态
        deliverToReviewVisible.value = !deliverToReviewVisible.value;
        break;
      // 打开减签弹窗
      case 'loseSignVisible':
        // 切换减签弹窗的显示状态
        loseSignVisible.value = !loseSignVisible.value;
        break;
      // 打开回退弹窗
      case 'rollbackVisible':
        // 切换回退弹窗的显示状态
        rollbackVisible.value = !rollbackVisible.value;
        break;
      // 打开抄送弹窗
      case 'makeCopyVisible':
        // 设置当前操作类型
        currentType.value = item;
        // 切换抄送弹窗的显示状态
        makeCopyVisible.value = !makeCopyVisible.value;
        break;
    }
  };
  /**
   * 获取taskId对应的详情
   * @param taskId
   * 1、获取流程数据
   * 2、获取表单数据
   * 	2.1 主流程、业务流程(type=0 表单设计)、子流程 使用EverightForm表单来渲染表单值
   * 	2.2 业务流程(type=1 使用系统表单来渲染表单值)
   */
  const modelContentData = ref()
  const getTaskDetail = () => {
    validateForm.value.loading = true;
    processTaskApprovalInfo({
      instanceId:  instanceId.value,
      instanceState: instanceState.value,
    })
      .then((data) => {
        currentDataDetail.value = data;
        loadTriggerLogs();
        //用于模块详情跳转过来流程详情，手动添加到store
        // if(route.query?.instanceId) {
        //   taskProcessInfo.setCurrentTaskRow({
        //     processType: data.processType,
        //     instanceId: data.instanceId,
        //     taskId: data.taskId,
        //     instanceState: data.instanceState,
        //     createTime: data.createTime,
        //     createBy: data.createBy,
        //     processName: data.processName
        //   });
        // }
        const activeList = data.processApprovals;
        activeList.forEach((v) => {
          v.local_timestamp = v.id && formatTimestamp(v.createTime);
          const _content = v.content;
          v.local_nodeUserList = _content?.nodeUserList || [];
          v.local_nodeRoleList = _content?.nodeRoleList || [];
          v.local_content = _content?.opinion;
        });
        activeData.value = activeList;
        try {
          modelContentData.value = JSON.parse(data.modelContent || '{}');
          const modelContent = JSON.parse(data.modelContent || '{}');
          const modelContent_config = modelContent.nodeConfig; // ?? modelContent.childNode
          if (modelContent_config) {
            package_modelContentConfig(modelContent_config, data.renderNodes || {});
          }
          modelContentConfig.value = modelContent_config || {};
          window.modelContentConfig = modelContentConfig;
          /* 允许转交 允许加减签 允许回退 start */
          if (props.currentTaskType === 'pendingApproval') {
            allowTransfer.value = data?.allowTransfer;
            allowAppendNode.value = data?.allowAppendNode;
            allowRollback.value = data?.allowRollback;
            allowCc.value = data?.allowCc;
          }
          if (data?.taskType !== 0) {
            allowReject.value = true;
          }
          if (props.currentTaskType === 'myApplication') {
            allowRevocation.value = data.processSetting.allowRevocation;
          }
          /* 允许转交 允许加减签 允许回退 end */

          /* 这里主要是表单设计的逻辑 start */
          let formContent = null;
          const { processType } = currentDataDetail.value;
          if (processType === 'business') {
            currentObj.value = data;
            if (data?.formTemplate.type === 1) {
              // 这里包裹获取到流程表单数据
              const formContentObj = JSON.parse(data.formContent);

              dyVueForm.value = {
                ...formContentObj,
                flowFormConfig: data.formConfig ?? [{ label: '默认已读', id: '1', opera: '0' }],
                allData: data,
              };
              // dyVueComponent.value = markRaw(defineAsyncComponent(() => import('@/views/bpm/test/test1.vue')))
              if (data.formTemplate.pcUrl && modules[data.formTemplate.pcUrl]) {
                dyVueComponent.value = defineAsyncComponent(async () => await /* @vite-ignore */ modules[data.formTemplate.pcUrl]());
              }
              return;
            } else {
              formContent = data.formContent;
            }
          } else {
            formContent = data.formContent;
          }
          cur_processForm_str = formContent;
          const processForm = JSON.parse(cur_processForm_str);
          const { formStructure, formData } = processForm;
          const formConfig = data.formConfig || [];
          cur_formStructure = formStructure; // 存储一份
          let newFields = cur_formStructure.fields;
          let newFieldsList = cur_formStructure.list;

          // pendingApproval, 除了[待审批]这个状态, 其余只能读取
          if (props.currentTaskType !== 'pendingApproval') {
            newFields.map((item1) => (item1.options.disabled = true));
          } else {
            let idx = 0;
            while (idx < newFields.length) {
              const _field = newFields[idx];
              const matchingFormItem = formConfig.find((formItem) => formItem.id == _field.id);
              if (matchingFormItem) {
                // 如果找到匹配的对象，且opera为'2'，则删除newFields中的对象
                if (matchingFormItem.opera === '2') {
                  // fields 配置是准确的
                  newFields.splice(idx, 1);
                  // list 配置是跟随 fields 配置 顺序来(通过id 查找 id 只在第一次创建 才有效(修改编辑不会同步))
                  newFieldsList.splice(idx, 1);
                  idx--;
                } else {
                  // 否则，将opera属性添加到newFields中的对象
                  _field.opera = matchingFormItem.opera;
                  // '0': 只读 '1': 编辑 '2': 隐藏
                  _field.options.disabled = ['0', '1'].indexOf(matchingFormItem.opera) > -1 ? !Number(matchingFormItem.opera) : false;
                }
              }
              idx++;
            }
          }
          cur_formStructure = {
            ...cur_formStructure,
            fields: newFields,
            list: newFieldsList,
          };
          // 加载当前审批节点附加子表单（actionUrl 格式: "templateId:templateName"）
          subFormMeta.value = { id: '', name: '', structure: null };
          if (data.actionUrl && (data.allowRefuse || data.allowRejection)) {
            const [tplId, tplName] = String(data.actionUrl).split(':');
            if (tplId) {
              formTemplateApi.formTemplateDetailApi(tplId).then((tplRes: any) => {
                if (tplRes?.content) {
                  const structure = typeof tplRes.content === 'string' ? JSON.parse(tplRes.content) : tplRes.content;
                  subFormMeta.value = { id: tplId, name: tplName || tplRes.name || '补充表单', structure };
                  nextTick(() => {
                    ERSubFormRef.value?.setData?.(structure);
                  });
                }
              }).catch((err: any) => console.error('[NodeSubForm] load failed:', err));
            }
          }
          cur_formData = formData;
          localProcessForm.value = processForm;
          // flowStore.setProcessForm(cur_processForm_str)
          nextTick(() => {
            if (EReditorRef.value?.setData) {
              EReditorRef.value.setData(cur_formStructure, formData);
            } else {
              setTimeout(() => EReditorRef.value?.setData?.(cur_formStructure, formData), 120);
            }
          });
          validateForm.value.rule = newFields;
          /* 这里主要是表单设计的逻辑 end */
        } catch (e) {
          console.error('解析 descItems 数据出现问题', e);
          // descItemsData.value.list = []
          validateForm.value.rule = [];
        }
      })
      .finally(() => {
        validateForm.value.loading = false;
      });
  };

  const processInfo = ref({ name: '', id: '', instanceId: '', visible: false });
  const lookOaSubProcess = (oaFromUrl) => {
    window.open(oaFromUrl);
  };

  //删除流程
  const onDeleteFLow = async () => {
    await deleteFlow([currentDataDetail.value.instanceId]).then((res) => {
      closeDetailEv()
    })
  }

  /**
   * 详情页面操作按钮回调
   */
  const closeDetailEv = () => {
    ElMessage({
      message: '操作成功',
      type: 'success',
    });
    setTimeout(() => {
      if (currentType.value === 'review' || currentType.value === 'makeCopy') {
        // 评论按钮，不要刷新左侧的列表，只更新右侧的详情即可
        getTaskDetail();
        return;
      }
    router.back()
    //   taskProcessInfo.refresh = true;
    //   taskProcessInfo.setCurrentTaskRow({});
    }, 1000);
  };

  /** 认领任务 **/
  const claimTaskEv = async () => {
    ElMessageBox.confirm('确定认领当前审批流程？', '提示', {
      confirmButtonText: '确认',
      cancelButtonText: '取消',
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        const data = await processClaimTaskApi(currentDataDetail.value?.taskId);
        if (!data) return;
        closeDetailEv();
      })
      .catch(() => {
        console.log('取消');
      });
  };

  const handleDelete = () => {
    ElMessageBox.confirm(`删除后流程将无法恢复，确定删除流程“${currentDataDetail.value?.processName}”吗？`, '提示', {
      confirmButtonText: '确认',
      cancelButtonText: '取消',
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        const data = await processInstanceRemoveApi(currentDataDetail.value?.instanceId);
        if (!data) return;
        closeDetailEv();
      })
      .catch(() => {
        console.log('取消');
      });
  };

  const formatBeginTime = (val: any) => {
    if (!val) return '-';
    const num = Number(val);
    if (!Number.isNaN(num) && String(val).trim().length >= 10) {
      return formatTimestamp(num);
    }
    return formatTimestamp(val) || String(val);
  };

  const openUrgeModal = () => {
    const item = currentDataDetail.value;
    ElMessageBox.confirm(`是否对流程${item.processName} 发起催办？`, '提示', {
      confirmButtonText: '确认',
      cancelButtonText: '取消',
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        await progressUrgeApi(currentDataDetail.value?.instanceId);
        ElMessage.success('催办提醒已发送至当前审批人站内信');
      })
      .catch(() => {
        // Handle the cancel action if needed
        console.log('取消');
      });
  };

  /**
   * 监听同级子组件的instanceId的值变化 这里可能也有实例Id
   * 1、监听instanceId的值变化，如果值有变化，则重新获取审批详情
   * 2、如果instanceId没有值，则不请求接口，暂时暂无数据img
   */
  watch(
    () => currentDataDetail.value?.instanceId,
    (nValue, oValue) => {
      console.log('nValue1111====>',nValue);
      if(route.query?.instanceId) return
      if (!nValue) return;
      nextTick(() => {
        // getTaskDetail();
      });
    }
  );

  onMounted(() => {
    console.log('props1111',props);
    
      processTaskPageAllFlowApi({ page: 1, pageSize: 10, data: { instanceId: props.instanceId } }).then((res) => {
        // taskProcessInfo.setCurrentTaskRow(res.records[0]);
        nextTick(() => {
            getTaskDetail();
        })
        
      });
  });
</script>

<style scoped lang="scss">
  .flow-detail-content {
    height: 100%;
    overflow: hidden;
    background: var(--el-bg-color);
    border-radius: 6px;
    flex: 1;
    // max-height: calc(100vh - 126px);
    .flow-detail-container {
      display: flex;
      flex-direction: column;
      position: relative;
      //z-index: 0;
      height: 100%;
      overflow: hidden;

      max-height: calc(-126px + 100vh);
    }

    // 通过、不通过样式
    .flow-status-stamp {
      position: absolute;
      right: 60px;
      top: 10px;
      z-index: 99;
    }

    // 头部
    .flow-header-box {
      font-weight: 400;
      font-size: 13px;
      border-bottom: 1px solid var(--el-border-color);
      padding: 0 20px;
      height: 39px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      color: var(--el-color-info);
      .action-area {
        display: flex;
        gap: 4px;
        .action-item {
          cursor: pointer;
          display: flex;
          align-items: center;
        }
      }
    }

    // 内容体
    .flow-detail-box {
      //height: calc(100% - 92px);
      //overflow: hidden;
      //overflow-y: auto;
      flex: 1;
      min-height: 0;
      padding: 0 20px;
      display: flex;
      flex-direction: column;
      height: 100%;
      .header-box {
        display: flex;
        flex-direction: column;
        justify-content: center;
        padding-bottom: 10px;
        // padding-top: 20px;
        .summary-info {
          display: flex;
          align-items: center;
          padding-top: 10px;
          font-size: 24px;
          .title {
            font-family:
              PingFangSC-Semibold,
              PingFang SC;
            color: var(--el-text-color-primary);
          }
        }
        .initiator-info {
          display: flex;
          align-items: center;
          margin-top: 16px;
          .begin-time {
            margin-left: 16px;
            font-weight: 350;
            color: var(--el-text-color-placeholder);
            font-size: 13px;
            -webkit-user-select: none;
            user-select: none;
          }
        }
      }
      .area-divider {
        border-bottom: 1px solid var(--el-border-color);
        margin: 20px 0;
        //position: relative;
      }
      .scroll-wrap {
        position: relative;
        overflow: hidden;
        overflow-y: auto;
        flex: 1;
        padding-bottom: 10px;
        .tags-desc {
          position: absolute;
          left: 6px;
          top: 10px;
          z-index: 1;
        }

        :deep(.zoom-scale) {
          position: absolute;
          top: 16px;
          right: 16px;
        }
      }
    }

    // 底部
    .flow-actions {
      display: flex;
      align-items: center;
      justify-content: flex-end;
      height: 52px;
      //border-top: 1px solid var(--color-neutral-3);
      border-top: 1px solid var(--el-border-color-light);
      background: var(--el-bg-color);
      padding: 0 20px;
    }
  }

  .comment-content {
    user-select: none;
    margin-top: 4px;
    padding: 8px;
    border-radius: 4px;
    background-color: var(--el-bg-color-page);
  }

  .timeline-box {
    margin-left: 5px;
  }

  :deep(.el-timeline-item__timestamp) {
    margin-left: 6px;
  }

  // 修改everright 表单的样式
  .self-Everright-formEditor {
    :deep(.Everright-formEditor-selectElement) {
      padding: 0px 16px;
    }
  }
  // 打印时 样式
  .form-wrap--print {
    //.form-wrap {
    // 非编辑情况下样式 调整
    :deep(.Everright-formEditor-InlineLayout) {
      .el-form-item {
        border: 1px solid #000;
        margin-bottom: 0;
        .el-form-item__label {
          padding: 0 6px;
        }
        .el-form-item__content {
          border-left: 1px solid #000;
          // 富文本
          .Everright-ckeditor-Main {
            .Everright-ckeditor-Main__toolbar {
              display: none;
            }
            .ck-content {
              border: 0 !important;
              height: max-content;
            }
          }
          // 签名
          .Everright-formEditor-FormTypesSignature_pc {
            border: 0;
          }
          // 角色
          .Everright-formEditor-FormTypesSelectRole_pc,
          .Everright-formEditor-FormTypesSelectUser_pc {
            .avatar .name {
              max-width: unset;
            }
          }
          // 部门（el-cascader）
          //.Everright-formEditor-FormTypesSelectDepart_pc {
          .el-cascader {
            .el-input__wrapper {
              background-color: transparent;
              box-shadow: unset;
            }
            .el-input__suffix {
              display: none;
            }
          }
          // 选择字典（.el-select）
          //.Everright-formEditor-FormTypesSelectDict_pc {
          .el-select {
            .el-input {
              &__wrapper {
                background-color: transparent;
                box-shadow: unset;
              }
              &__suffix {
                display: none;
              }
            }
          }
          // input
          .el-input {
            &__wrapper {
              background-color: transparent;
              box-shadow: unset;
            }
            &__suffix {
              display: none;
            }
          }
        }
      }
      & + .Everright-formEditor-InlineLayout {
        .el-form-item {
          border-top: 0;
        }
      }
    }
  }
  .float-right {
    position: fixed;
    right: 5px;
    width: 10px;
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: center;
    top: 38%;
    padding: 6px 16px;
    font-size: 16px;
    color: var(--el-color-primary);
    font-weight: 500;
    border-radius: 2px;
    cursor: pointer;
    transition: 0.3s all;
    background: #fff;
    font-weight: bold;
    font-family: '微软雅黑';
    &:hover {
      box-shadow:
        0 6px 16px 0 rgba(0, 0, 0, 0.08),
        0 3px 6px -4px rgba(0, 0, 0, 0.12),
        0 9px 28px 8px rgba(0, 0, 0, 0.05);
      transform: translateX(-5px);
    }
  }
</style>
