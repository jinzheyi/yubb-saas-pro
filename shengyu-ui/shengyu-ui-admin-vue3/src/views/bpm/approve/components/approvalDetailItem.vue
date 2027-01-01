<template>
  <div class="flow-detail-content">
    <div class="flow-detail-container">
      <!-- 值为空 -->
      <div v-if="!currentDataDetail?.instanceId" class="flow-empty-detail-box">
        <el-empty :description="$t('bpm.k0797')" />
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
              <el-tooltip effect="dark" :content="$t('bpm.k0642')" placement="bottom">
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
              <div class="title">
                {{ currentDataDetail?.title || currentDataDetail?.processName }}
                <el-tag v-if="currentDataDetail?.urgent" size="small" type="danger" effect="dark" class="ml-2">{{ $t('ui.urgent') }}</el-tag>
                <span
                  v-if="currentDataDetail?.title && currentDataDetail?.processName && currentDataDetail.title !== currentDataDetail.processName"
                  class="ml-1 text-xs font-normal text-slate-400"
                >
                  （{{ currentDataDetail.processName }}）
                </span>
              </div>
              <FlowStatusTag :status="currentDataDetail?.instanceState" />
            </div>
            <div class="initiator-info">
              <FlowNodeAvatar
                :id="currentDataDetail?.createId"
                :name="currentDataDetail?.createBy"
                :avatar="currentDataDetail?.createAvatar || ''"
              />
              <div class="begin-time">{{ formatBeginTime(currentDataDetail?.createTime) }} 提交</div>
            </div>
          </div>
          <!-- 触发器失败横幅 -->
          <el-alert
            v-if="failedTriggerLogs.length"
            class="mb-3"
            type="error"
            :closable="false"
            show-icon
          >
            <template #title>
              <span>
                本流程有 {{ failedTriggerLogs.length }} 条触发器执行失败<template v-if="deadTriggerLogs.length">（其中 {{ deadTriggerLogs.length }} 条已彻底失败）</template>{{ $t('bpm.k1480') }}
              </span>
              <el-button link type="primary" size="small" @click="tabName = 'TriggerLogs'">{{ $t('bpm.k0846') }}</el-button>
            </template>
          </el-alert>
          <!-- AI 自动预审结果 -->
          <el-alert
            v-if="aiReviewInfo"
            class="mb-3"
            :type="aiReviewInfo.decision === 'REJECT' ? 'error' : aiReviewInfo.decision === 'AGREE' ? 'success' : 'info'"
            :closable="false"
            show-icon
          >
            <template #title>
              <span class="font-medium">
                AI 自动预审：{{ aiReviewInfo.decision === 'AGREE' ? '建议通过' : aiReviewInfo.decision === 'REJECT' ? '建议拒绝' : '建议人工复核' }}
              </span>
              <el-tag v-if="aiReviewInfo.riskLevel" size="small" class="ml-2" :type="aiReviewInfo.riskLevel === 'HIGH' ? 'danger' : aiReviewInfo.riskLevel === 'MEDIUM' ? 'warning' : 'success'">
                风险 {{ aiReviewInfo.riskLevel }}
              </el-tag>
            </template>
            <div class="text-[13px] leading-6">
              <div v-if="aiReviewInfo.summary">摘要：{{ aiReviewInfo.summary }}</div>
              <div v-if="aiReviewInfo.advice">意见：{{ aiReviewInfo.advice }}</div>
            </div>
          </el-alert>
          <!-- 定时/延迟节点倒计时 -->
          <div
            v-if="pendingTimerTasks.length"
            class="mb-3 rounded-lg border border-amber-200 bg-amber-50/70 px-3 py-2"
          >
            <div
              v-for="t in pendingTimerTasks"
              :key="t.taskId"
              class="flex flex-wrap items-center gap-x-2 gap-y-1 text-[13px] text-amber-800"
            >
              <el-icon><Timer /></el-icon>
              <span>定时节点「{{ t.taskName || t.taskKey }}」</span>
              <span>预计 {{ timerExecTimeText(t.expireTime) }} 自动执行</span>
              <el-tag size="small" type="warning" effect="light">{{ timerCountdownText(t.expireTime) }}</el-tag>
              <el-button
                link
                type="primary"
                size="small"
                :loading="earlyReleaseTaskId === t.taskId"
                @click="handleEarlyRelease(t)"
              >{{ $t('bpm.k0698') }}</el-button>
            </div>
          </div>
          <!-- 父子流程关联穿透条 -->
          <div
            v-if="currentDataDetail?.parentInstanceId || (currentDataDetail?.subInstances && currentDataDetail.subInstances.length)"
            class="mb-3 flex flex-wrap items-center gap-2 rounded-lg border border-indigo-100 bg-indigo-50/60 px-3 py-2 text-[13px]"
          >
            <template v-if="currentDataDetail?.parentInstanceId">
              <span class="text-slate-600">{{ $t('bpm.k0841') }}</span>
              <el-link type="primary" :underline="false" @click="openLinkedInstance(currentDataDetail.parentInstanceId, currentDataDetail.parentProcessName)">
                {{ currentDataDetail.parentProcessName || `流程 #${currentDataDetail.parentInstanceId}` }}（查看主流程）
              </el-link>
            </template>
            <template v-if="currentDataDetail?.subInstances && currentDataDetail.subInstances.length">
              <span class="text-slate-600">{{ $t('bpm.k0190') }}</span>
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
            <template v-if="currentDataDetail?.processType === 'business' && currentObj?.formTemplate?.type === 1">
              <component :is="dyVueComponent" ref="dyVueComponentRef" @form-valid="openComment('consentOrRefuseVisible', 'agree')"/>
            </template>
            <!-- 表单设计 -->
            <template v-else>
              <div
                v-loading="validateForm.loading"
                class="form-wrap self-Everright-formEditor"
                :class="{ 'er-paper-readonly': isPaperReadonly }"
              >
                <er-form-preview v-show="validateForm.rule.length" ref="EReditorRef" :file-upload-u-r-i="uploadFileApi" :is-show-complete-button="false" />
                <LeNoData v-if="!validateForm.rule.length" message="表单无数据" />
              </div>
            </template>
            <!-- 当前节点附加子表单（多挂载：每张子表单独立卡片/数据域，互不合并） -->
            <div
              v-for="(sf, sfIdx) in visibleSubForms"
              :key="sf.id"
              class="mt-4 rounded-xl border border-slate-200 bg-white p-4"
            >
              <div class="mb-3 flex items-center justify-between border-b border-slate-100 pb-2">
                <span class="text-[14px] font-semibold text-slate-800">
                  <el-tag size="small" type="info" class="mr-2">补充表单 {{ sfIdx + 1 }}/{{ visibleSubForms.length }}</el-tag>
                  {{ sf.name }}
                </span>
                <el-tag size="small" type="primary" effect="light">{{ $t('bpm.k0601') }}</el-tag>
              </div>
              <er-form-preview
                :ref="(el) => setSubFormRef(sfIdx, el)"
                :file-upload-u-r-i="uploadFileApi"
                :is-show-complete-button="false"
              />
            </div>

            <!-- 表单下方直接衔接泛微风格流转意见（一屏联动浏览） -->
            <div v-if="activeData.length > 0" class="mt-6 border-t border-slate-200 pt-4">
              <FlowOpinionList :steps="activeData" />
            </div>
          </div>
          <!-- 流程图 -->
          <div v-show="tabName === 'FlowChart'" class="scroll-wrap">
            <div class="tags-desc">
              <!--0: 已执行  1正在执行-->
              <el-tag style="margin-left: 4px" type="success" size="small">{{ $t('ui.executed') }}</el-tag>
              <el-tag style="margin-left: 4px" type="warning" size="small">{{ $t('ui.running') }}</el-tag>
              <el-tag style="margin-left: 4px" type="info" size="small">{{ $t('ui.unexecuted') }}</el-tag>
            </div>
            <ScWorkflow style="overflow-x: auto" :model-value="modelContentConfig" :process-form="localProcessForm" disabled />
          </div>
          <!-- 审批记录 -->
          <div v-show="tabName === 'ApprovalRecord'" class="scroll-wrap">
            <FlowOpinionList v-if="activeData.length > 0" :steps="activeData" />
            <el-empty v-else :description="$t('bpm.k0792')" style="margin: 40px 0" />
          </div>
          <!-- 流程状态 -->
          <div v-show="tabName === 'ProcessState'" class="scroll-wrap">
            <el-table :data="processStateRows" border size="small" style="width: 100%">
              <el-table-column prop="nodeName" label="节点名称" min-width="140" />
              <el-table-column prop="operator" label="操作/待办人" min-width="130" />
              <el-table-column prop="deptName" label="部门" min-width="120" />
              <el-table-column prop="statusText" label="状态" width="110" />
              <el-table-column prop="receivers" label="流转接收人" min-width="140" />
              <el-table-column prop="timeText" label="操作时间" width="170" />
            </el-table>
          </div>
          <!-- 相关资源 -->
          <div v-show="tabName === 'RelatedResources'" class="scroll-wrap">
            <el-table v-if="relatedResources.length" :data="relatedResources" border size="small" style="width: 100%">
              <el-table-column prop="fileName" label="文件名称" min-width="200">
                <template #default="{ row }">
                  <a :href="row.url" target="_blank" rel="noopener noreferrer" class="text-indigo-600 hover:underline">{{ row.fileName }}</a>
                </template>
              </el-table-column>
              <el-table-column prop="source" label="来源环节" min-width="140" />
              <el-table-column prop="uploader" label="上传人" width="120" />
              <el-table-column prop="timeText" label="上传时间" width="170" />
            </el-table>
            <el-empty v-else description="暂无相关附件资源" style="margin: 40px 0" />
          </div>
          <!-- 触发器审计日志 -->
          <div v-show="tabName === 'TriggerLogs'" class="scroll-wrap">
            <el-table :data="triggerLogs" border size="small" style="width: 100%">
              <el-table-column prop="nodeName" :label="$t('bpm.k1154')" min-width="120" />
              <el-table-column prop="actionCode" :label="$t('bpm.k0249')" width="120" />
              <el-table-column :label="$t('bpm.k0649')" width="110">
                <template #default="{ row }">
                  <el-tag v-if="row.execStatus === 1" type="success" size="small">{{ $t('bpm.k0618') }}</el-tag>
                  <el-tag v-else-if="row.execStatus === 2" type="warning" size="small">{{ $t('bpm.k0404') }}</el-tag>
                  <el-tag v-else-if="row.execStatus === 3" type="danger" size="small">{{ $t('bpm.k0609') }}</el-tag>
                  <el-tag v-else type="info" size="small">{{ $t('ui.running') }}</el-tag>
                </template>
              </el-table-column>
              <el-table-column prop="retryCount" :label="$t('bpm.k1439')" width="80" align="center" />
              <el-table-column prop="durationMs" :label="$t('bpm.k1078')" width="85" align="center" />
              <el-table-column prop="requestUrl" :label="$t('bpm.k1220')" min-width="160" show-overflow-tooltip />
              <el-table-column :label="$t('bpm.k0354')" min-width="180" show-overflow-tooltip>
                <template #default="{ row }">
                  <span v-if="row.errorMsg" class="text-red-500">{{ row.errorMsg }}</span>
                  <span v-else>{{ row.responseStatus ? `[${row.responseStatus}] ` : '' }}{{ row.responseBody || '-' }}</span>
                </template>
              </el-table-column>
              <el-table-column :label="$t('ui.actions')" width="100" fixed="right">
                <template #default="{ row }">
                  <el-button
                    v-if="row.execStatus === 2 || row.execStatus === 3"
                    link
                    type="primary"
                    size="small"
                    :loading="retryingLogId === row.id"
                    @click="handleRetryTrigger(row)"
                  >
                    {{ $t('bpm.k0050') }}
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
          <el-button v-if="canApproveTask" :icon="MagicStick" :loading="aiReviewLoading" @click="openAiReview">{{ $t('bpm.k0014') }}</el-button>
          <el-button
            v-if="canUrgeTask"
            :icon="Bell"
            @click="openUrgeModal"
            >{{ $t('bpm.k0153') }}</el-button
          >
          <el-button v-if="isActiveInstance" :icon="ChatLineSquare" @click="openComment('reviewVisible', 'review')">{{ $t('ui.comment') }}</el-button>
          <el-button v-if="canApproveTask" :icon="Check" type="primary" @click="handleFormValid()"
            >{{ $t('bpm.k0325') }}</el-button
          >
          <el-button
            :icon="Check"
            v-if="isActiveInstance && currentDataDetail.allowReSubmit"
            :loading="resubmitLoading"
            type="primary"
            @click="handleFormValid('launch')"
            >{{ $t('bpm.k1429') }}</el-button
          >
          <el-button
            v-if="canApproveTask && currentDataDetail.allowRefuse"
            :icon="Close"
            type="danger"
            :title="$t('bpm.k0664')"
            @click="openComment('consentOrRefuseVisible', 'refuse')"
            >{{ $t('bpm.k0665') }}</el-button
          >
          <el-button
            v-if="isActiveInstance && !!currentDataDetail.reclaimTaskId"
            :icon="Close"
            type="warning"
            :title="$t('bpm.k0733')"
            @click="openComment('TakeBack', 'back')"
            >{{ $t('bpm.k0732') }}</el-button
          >
          <el-button
            v-if="canApproveTask && currentDataDetail.allowRejection"
            :icon="Close"
            type="warning"
            :title="$t('bpm.k1459')"
            @click="openComment('consentOrRefuseVisible', 'reject')"
            >{{ $t('bpm.k1455') }}</el-button
          >
          <el-button
            v-if="isActiveInstance && !isReturnedToInitiator && currentDataDetail.allowReclaim"
            :icon="Close"
            type="warning"
            :title="$t('bpm.k0718')"
            @click="openComment('reviewVisible', 'revoke')"
            >{{ $t('bpm.k0717') }}</el-button
          >
          <el-popconfirm :title="$t('bpm.k1008')" @confirm="onDeleteFLow" v-if="isActiveInstance && currentDataDetail.allowDelete">
            <template #reference>
              <el-button :icon="Close" type="danger">{{ $t('ui.delete') }}</el-button>
            </template>
          </el-popconfirm>
          
            <!-- <el-button v-if="currentTaskType === 'pendingClaim'" :icon="Close" @click="claimTaskEv">认领</el-button> -->

            <template v-if="isDraftInstance">
              <el-button :loading="resubmitLoading" :icon="Check" type="primary" @click="handleFormValid('launch')">{{ $t('ui.startApproval') }}</el-button>
              <el-button :loading="resubmitLoading" type="info" @click="handleFormValid('saveDraft')">{{ $t('ui.saveDraft') }}</el-button>
              <el-button type="danger" icon="Delete" @click="handleDelete">{{ $t('ui.delete') }}</el-button>
            </template>

            <el-dropdown
              v-if="hasMoreActions"
              style="margin-left: 12px"
            >
              <el-button :icon="More">{{ $t('ui.more') }}</el-button>
              <template #dropdown>
                <el-dropdown-menu>
                  <el-dropdown-item v-if="currentDataDetail.allowCc" @click="openComment('makeCopyVisible', 'makeCopy')">
                    <el-icon><DArrowLeft /></el-icon>
                    {{ $t('ui.cc') }}
                  </el-dropdown-item>
                  <el-dropdown-item v-if="canApproveTask && currentDataDetail.allowTransfer" @click="openComment('deliverToReviewVisible')">
                    <el-icon><DArrowLeft /></el-icon>
                    {{ $t('bpm.k1329') }}
                  </el-dropdown-item>
                  <el-dropdown-item v-if="canApproveTask && currentDataDetail.allowRollback" @click="openComment('rollbackVisible')">
                    <el-icon><Switch /></el-icon>
                    {{ $t('bpm.k0361') }}
                  </el-dropdown-item>
                  <el-dropdown-item v-if="canApproveTask && currentDataDetail.allowAppendNode" @click="openComment('addSignVisible')">
                    <el-icon><Plus /></el-icon>
                    {{ $t('bpm.k0242') }}
                  </el-dropdown-item>
                  <el-dropdown-item v-if="canApproveTask && currentDataDetail.allowAppendNode" @click="openComment('loseSignVisible')">
                    <el-icon><Minus /></el-icon>
                    {{ $t('bpm.k0460') }}
                  </el-dropdown-item>
                </el-dropdown-menu>
              </template>
            </el-dropdown>
        </div>
      </template>
    </div>

    <!-- AI 审单助手抽屉 -->
    <el-drawer v-model="aiReviewVisible" :title="$t('bpm.k0015')" size="440px" append-to-body>
      <div v-if="aiReviewLoading" class="flex flex-col items-center justify-center py-12 text-slate-500">
        <el-icon class="is-loading" :size="28"><Loading /></el-icon>
        <div class="mt-3 text-sm">{{ $t('bpm.k0868') }}</div>
      </div>
      <el-alert
        v-else-if="aiReviewError"
        type="error"
        :closable="false"
        :title="aiReviewError"
        show-icon
        class="mb-3"
      />
      <div v-else-if="aiReviewResult && !aiReviewResult.success" class="py-6">
        <el-alert type="warning" :closable="false" show-icon :title="aiReviewResult.errorMessage || $t('bpm.k0016')" />
        <div class="mt-3 text-xs text-slate-400">
          {{ $t('bpm.k1222') }}
        </div>
      </div>
      <div v-else-if="aiReviewResult" class="space-y-4">
        <div class="flex flex-wrap items-center gap-2">
          <el-tag :type="riskTagType" size="small">风险等级：{{ riskText }}</el-tag>
          <el-tag :type="actionTagType" size="small">建议：{{ actionText }}</el-tag>
          <el-tag v-if="aiReviewResult.confidence != null" size="small" type="info">
            置信度 {{ Math.round((aiReviewResult.confidence || 0) * 100) }}%
          </el-tag>
          <el-tag v-if="aiReviewResult.degraded" size="small" type="warning">{{ $t('bpm.k1445') }}</el-tag>
        </div>
        <div class="rounded-lg border border-slate-200 bg-slate-50/60 p-3">
          <div class="mb-1 text-xs font-semibold text-slate-500">{{ $t('bpm.k0260') }}</div>
          <div class="text-sm leading-6 text-slate-800">{{ aiReviewResult.summary || '-' }}</div>
        </div>
        <div>
          <div class="mb-1 text-xs font-semibold text-slate-500">{{ $t('bpm.k1454') }}</div>
          <ul v-if="aiReviewResult.riskPoints && aiReviewResult.riskPoints.length" class="m-0 list-disc space-y-1 pl-5 text-sm text-slate-700">
            <li v-for="(point, idx) in aiReviewResult.riskPoints" :key="idx">{{ point }}</li>
          </ul>
          <div v-else class="text-sm text-slate-400">{{ $t('bpm.k0831') }}</div>
        </div>
        <div class="rounded-lg border border-blue-100 bg-blue-50/60 p-3">
          <div class="mb-1 flex items-center justify-between">
            <span class="text-xs font-semibold text-slate-500">{{ $t('bpm.k0547') }}</span>
            <el-button link type="primary" size="small" @click="copyAiComment">{{ $t('bpm.k0389') }}</el-button>
          </div>
          <div class="whitespace-pre-wrap text-sm leading-6 text-slate-800">{{ aiReviewResult.suggestedComment || '-' }}</div>
        </div>
        <div class="flex items-center justify-between text-xs text-slate-400">
          <span>模型：{{ aiReviewResult.model || '-' }}<template v-if="aiReviewResult.totalTimeMs"> · 耗时 {{ aiReviewResult.totalTimeMs }} ms</template></span>
          <el-button link type="primary" size="small" @click="openAiReview">{{ $t('bpm.k1427') }}</el-button>
        </div>
        <div class="text-xs leading-5 text-slate-400">
          {{ $t('bpm.k0702') }}
        </div>
      </div>
      <el-empty v-else :description="$t('bpm.k0950')" :image-size="64">
        <el-button type="primary" @click="openAiReview">{{ $t('bpm.k0556') }}</el-button>
      </el-empty>
    </el-drawer>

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

    <div class="float-right" @click="handleMouseEnter" v-if="currentDataDetail?.processType === 'business' && currentObj?.formTemplate?.type === 1">{{ $t('bpm.k0479') }}</div>
  </div>
</template>

<script setup lang="ts">
  import useTaskProcessStore from '@/store/modules/taskProcess';
  import { computed, ref, nextTick, watch, markRaw, defineAsyncComponent, provide, onMounted, onUnmounted, getCurrentInstance } from 'vue';
  import FlowStatusStamp from '@/components/flowComponents/Flow/FlowStatusStamp.vue';
  import FlowStatusTag from '@/components/flowComponents/Flow/FlowStatusTag.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import FlowTypeDot from '@/components/flowComponents/Flow/FlowTypeDot.vue';
  import ApprovedRecordDrawer from '@/views/bpm/approve/components/approvedRecordDrawer.vue';
  import VerticalStep from '@/views/bpm/components/verticalStep.vue';
  import FlowOpinionList from '@/views/bpm/components/FlowOpinionList.vue';
  import { ChatLineSquare, Check, Close, Switch, DArrowLeft, Plus, Minus, More, Printer, Bell, MagicStick, Loading, Timer } from '@element-plus/icons-vue';
  import { reviewSummaryApi } from '@/api/bpm/ai';
  import { processTaskApprovalInfo, processClaimTaskApi, progressUrgeApi } from '@/api/bpm/processTask';
  import { processInstanceRemoveApi } from '@/api/bpm/processInstance';
  import { processLaunchApi } from '@/api/bpm/process';
  import { formatTimestamp } from '@/utils/datetime';
  import dayjs from 'dayjs';
  import ReviewDialog from './reviewDialog.vue';
  import AddSignDialog from './addSignDialog.vue';
  import ConsentOrRefuseDialog from './consentOrRefuseDialog.vue';
  import DeliverToReviewDialog from './deliverToReviewDialog.vue';
  import LoseSignDialog from './loseSignDialog.vue';
  import RollbackDialog from './rollbackDialog.vue';
  import makeCopyDialog from './makeCopyDialog.vue';
  import ViewProcessDialog from './ViewProcessDialog.vue';
  import { setDataSourceRuntimeContext, clearDataSourceRuntimeContext } from '@/components/flowComponents/packages/hooks/use-options-source';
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
        ElMessage.success(bt('bpm.k1118'));
      } else {
        ElMessage.warning(bt('bpm.k1438'));
      }
      await loadTriggerLogs();
    } finally {
      retryingLogId.value = null;
    }
  };
  // 触发器失败横幅：失败待重试（2）/ 彻底失败（3）
  const failedTriggerLogs = computed(() => triggerLogs.value.filter((log) => log.execStatus === 2 || log.execStatus === 3));
  const deadTriggerLogs = computed(() => failedTriggerLogs.value.filter((log) => log.execStatus === 3));
  // AI 自动预审结果（callAi 节点写入流程变量：aiDecision/aiAdvice/aiRiskLevel/aiSummary）
  const aiReviewInfo = ref<any>(null);
  // 定时/延迟节点倒计时
  const nowTs = ref(Date.now());
  let timerCountdownTimer: any = null;
  const pendingTimerTasks = computed(() => {
    const list = currentDataDetail.value?.pendingTimerTasks;
    return Array.isArray(list) ? list : [];
  });
  const timerCountdownText = (expireTime: any) => {
    if (!expireTime) return '';
    const target = new Date(expireTime).getTime();
    if (Number.isNaN(target)) return '';
    const diff = target - nowTs.value;
    if (diff <= 0) return bt('bpm.k0510');
    const totalSec = Math.floor(diff / 1000);
    const days = Math.floor(totalSec / 86400);
    const hours = Math.floor((totalSec % 86400) / 3600);
    const minutes = Math.floor((totalSec % 3600) / 60);
    const seconds = totalSec % 60;
    if (days > 0) return `剩余 ${days} 天 ${hours} 小时 ${minutes} 分`;
    if (hours > 0) return `剩余 ${hours} 小时 ${minutes} 分 ${seconds} 秒`;
    if (minutes > 0) return `剩余 ${minutes} 分 ${seconds} 秒`;
    return `剩余 ${seconds} 秒`;
  };
  const earlyReleaseTaskId = ref<any>(null);
  const handleEarlyRelease = async (t: any) => {
    try {
      await ElMessageBox.confirm(
        `确定提前放行定时节点「${t.taskName || t.taskKey}」吗？放行后将立即执行后续流转（仅发起人/管理员可操作）。`,
        '提前放行确认',
        { type: 'warning' },
      );
    } catch (e) {
      return;
    }
    earlyReleaseTaskId.value = t.taskId;
    try {
      await earlyReleaseTimerApi(String(t.taskId));
      ElMessage.success(bt('bpm.k0522'));
      await getTaskDetail();
    } catch (e: any) {
      ElMessage.error(e?.message || e?.msg || '提前放行失败');
    } finally {
      earlyReleaseTaskId.value = null;
    }
  };
  const timerExecTimeText = (expireTime: any) => {
    if (!expireTime) return '-';
    const date = new Date(expireTime);
    if (Number.isNaN(date.getTime())) return '-';
    const pad = (n: number) => String(n).padStart(2, '0');
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
  };
  // 节点附加子表单（多挂载）：每张子表单独立数据域，分区渲染
  const subFormList = ref<any[]>([]);
  const subFormRefs = ref<any[]>([]);
  const setSubFormRef = (idx: number, el: any) => {
    if (el) subFormRefs.value[idx] = el;
  };
  const isActiveInstance = computed(() => Number(currentDataDetail.value?.instanceState) === 0);
  const isDraftInstance = computed(() => Number(currentDataDetail.value?.instanceState) === -1);
  const isReturnedToInitiator = computed(() => {
    const detail = currentDataDetail.value || {};
    return Boolean(isActiveInstance.value && (detail.sponsor || detail.allowReSubmit));
  });
  const canApproveTask = computed(() => {
    const detail = currentDataDetail.value || {};
    return Boolean(isActiveInstance.value && detail.currentHandler && !detail.sponsor && !detail.allowReSubmit);
  });
  const canUrgeTask = computed(() => {
    const detail = currentDataDetail.value || {};
    return Boolean(
      isActiveInstance.value &&
      !isReturnedToInitiator.value &&
      (props.currentTaskType === 'myApplication' || detail.allowReclaim)
    );
  });
  const hasMoreActions = computed(() => {
    const detail = currentDataDetail.value || {};
    return Boolean(
      detail.allowCc ||
      (canApproveTask.value && (detail.allowRollback || detail.allowAppendNode || detail.allowTransfer))
    );
  });
  const canActNow = computed(() => {
    const detail = currentDataDetail.value || {};
    return Boolean(canApproveTask.value || (isActiveInstance.value && detail.allowReSubmit) || isDraftInstance.value);
  });
  const visibleSubForms = computed(() => (canApproveTask.value ? subFormList.value.filter((sf) => sf.id && sf.structure) : []));
  const showNodeSubForm = computed(() => visibleSubForms.value.length > 0);

  // 字段级权限应用（与主表单同规则：0 只读 / 1 编辑 / 2 隐藏 + 必填）
  const applyFieldPermissions = (structure: any, fieldPermissions: any[]) => {
    if (!structure || !Array.isArray(fieldPermissions) || !fieldPermissions.length) return structure;
    const hiddenIds = new Set<string>();
    (fieldPermissions || []).forEach((item: any) => {
      const id = item?.id != null ? String(item.id) : '';
      if (id && item.opera === '2') hiddenIds.add(id);
    });
    const filterLayoutNodes = (nodes: any[]): any[] =>
      (nodes || []).filter((node: any) => {
        if (node?.id != null && hiddenIds.has(String(node.id))) return false;
        if (Array.isArray(node?.list)) node.list = filterLayoutNodes(node.list);
        if (Array.isArray(node?.columns)) node.columns = filterLayoutNodes(node.columns);
        if (Array.isArray(node?.rows)) node.rows = filterLayoutNodes(node.rows);
        if (Array.isArray(node?.children)) node.children = filterLayoutNodes(node.children);
        return true;
      });
    const permById: Record<string, any> = {};
    (fieldPermissions || []).forEach((item: any) => {
      if (item?.id != null) permById[String(item.id)] = item;
    });
    const applyNode = (node: any) => {
      if (!node) return;
      if (node.id != null && permById[String(node.id)]) {
        const matched = permById[String(node.id)];
        node.options = node.options || {};
        node.options.disabled = ['0', '1'].indexOf(matched.opera) > -1 ? !Number(matched.opera) : false;
        if (matched.required === true && matched.opera === '1') {
          node.options.required = true;
        }
      }
      if (Array.isArray(node.list)) node.list.forEach(applyNode);
      if (Array.isArray(node.columns)) node.columns.forEach(applyNode);
      if (Array.isArray(node.rows)) node.rows.forEach(applyNode);
      if (Array.isArray(node.children)) node.children.forEach(applyNode);
    };
    (structure.fields || []).forEach(applyNode);
    return {
      ...structure,
      fields: (structure.fields || []).filter((f: any) => !(f?.id != null && hiddenIds.has(String(f.id)))),
      list: filterLayoutNodes(structure.list),
    };
  };
  // 逐张校验子表单（错误提示带子表单名称前缀，避免多表单校验混乱）
  const validateAllSubForms = (done: (valid: boolean) => void) => {
    const list = visibleSubForms.value;
    let idx = 0;
    const next = () => {
      if (idx >= list.length) return done(true);
      const sf = list[idx];
      const refEl = subFormRefs.value[idx];
      const formRef = refEl?.getSelfFormRef ? refEl.getSelfFormRef() : null;
      idx++;
      if (!formRef || !formRef.validate) return next();
      formRef.validate((valid: boolean) => {
        if (!valid) {
          ElMessage.error(`「${sf.name}」校验未通过，请检查必填项`);
          return done(false);
        }
        next();
      });
    };
    next();
  };

  const openLinkedInstance = (instanceId: any, name?: string, id?: any) => {
    processInfo.value = {
      name: name || `流程 #${instanceId}`,
      id: id || '',
      instanceId,
      visible: true,
    };
  };
  import { package_modelContentConfig, generatePrintTableData, createPrintTableHTML, printWithIframe } from './config.ts';
  import { processConsentTaskApi, earlyReleaseTimerApi } from '@/api/bpm/processTask';
  import { useRoute } from 'vue-router';
  import { useRouter } from 'vue-router';
  import { deleteFlow } from '@/api/bpm/processTask';
  import { convertToChinese } from '@/utils/common/compUtils'
  import html2pdf from 'html2pdf.js';
import { bt } from '@/utils/bpmI18n'

  
  const emit = defineEmits(['success', 'close']);
  const vmInstance = getCurrentInstance();
  const isHostedInDrawer = computed(() => Boolean(vmInstance?.vnode?.props?.onSuccess || vmInstance?.vnode?.props?.onClose));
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
        label: bt('bpm.k0458'),
        value: 'ApprovalInfo',
      },
      {
        label: bt('bpm.k0888'),
        value: 'FlowChart',
      },
      {
        label: `流转意见 (${activeData.value.length})`,
        value: 'ApprovalRecord',
      },
      {
        label: '流程状态',
        value: 'ProcessState',
      },
      {
        label: `相关资源 (${relatedResources.value.length})`,
        value: 'RelatedResources',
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

  // AI 审单助手
  const aiReviewVisible = ref(false);
  const aiReviewLoading = ref(false);
  const aiReviewResult = ref<any>(null);
  const aiReviewError = ref('');
  const riskText = computed(() => {
    const map: Record<string, string> = { LOW: '低风险', MEDIUM: '中风险', HIGH: '高风险' };
    return map[aiReviewResult.value?.riskLevel] || '中风险';
  });
  const riskTagType = computed(() => {
    const map: Record<string, string> = { LOW: 'success', MEDIUM: 'warning', HIGH: 'danger' };
    return map[aiReviewResult.value?.riskLevel] || 'warning';
  });
  const actionText = computed(() => {
    const map: Record<string, string> = { AGREE: '建议同意', REJECT: '建议拒绝', REVIEW: '建议人工复核' };
    return map[aiReviewResult.value?.suggestedAction] || '建议人工复核';
  });
  const actionTagType = computed(() => {
    const map: Record<string, string> = { AGREE: 'success', REJECT: 'danger', REVIEW: 'warning' };
    return map[aiReviewResult.value?.suggestedAction] || 'warning';
  });
  const openAiReview = async () => {
    if (!currentDataDetail.value?.instanceId) {
      return;
    }
    aiReviewVisible.value = true;
    aiReviewLoading.value = true;
    aiReviewError.value = '';
    try {
      const res: any = await reviewSummaryApi({
        instanceId: currentDataDetail.value.instanceId,
        taskId: currentDataDetail.value.taskId,
      });
      aiReviewResult.value = res || null;
      if (!res) {
        aiReviewError.value = 'AI 审单未返回结果';
      }
    } catch (e: any) {
      aiReviewError.value = e?.message || 'AI 审单调用失败，请稍后重试';
    } finally {
      aiReviewLoading.value = false;
    }
  };
  const copyAiComment = async () => {
    const text = aiReviewResult.value?.suggestedComment || '';
    if (!text) {
      ElMessage.warning(bt('bpm.k0793'));
      return;
    }
    try {
      await navigator.clipboard.writeText(text);
      ElMessage.success(bt('bpm.k0519'));
    } catch (e) {
      ElMessage.warning(bt('bpm.k0593'));
    }
  };

  // 各种操作弹窗显示隐藏 end
  const activeData = ref([]);
  provide('bpmApprovalRecords', activeData);

  const isPaperReadonly = computed(() => {
    const canEdit = canApproveTask.value || isDraftInstance.value || Boolean(currentDataDetail.value?.allowReSubmit);
    return !canEdit;
  });

  const processStateRows = computed(() => {
    return (activeData.value || [])
      .filter((item: any) => item && item.status !== 'end')
      .map((item: any) => {
        const content = item.content || {};
        const receivers = Array.isArray(content.receivers) && content.receivers.length
          ? content.receivers
          : Array.isArray(content.nodeUserList)
          ? content.nodeUserList
          : [];
        return {
          nodeName: item.taskName || '-',
          operator: Number(item.type) === 999 ? receivers.map((r: any) => r?.name).filter(Boolean).join('、') : item.createBy || '-',
          deptName: content.operatorDeptName || '-',
          statusText: item.typeName || (Number(item.type) === 999 ? '待处理' : '已提交'),
          receivers: Number(item.type) === 999 ? '-' : receivers.map((r: any) => r?.name).filter(Boolean).join('、') || '-',
          timeText: item.createTime ? dayjs(Number(item.createTime) || item.createTime).format('YYYY-MM-DD HH:mm:ss') : '-',
        };
      });
  });

  const relatedResources = computed(() => {
    const list: any[] = [];
    const seenUrls = new Set<string>();
    const parseMaybeJson = (val: any) => {
      if (typeof val !== 'string') return val;
      const trimmed = val.trim();
      if (!trimmed || (!trimmed.startsWith('{') && !trimmed.startsWith('['))) return val;
      try {
        return JSON.parse(trimmed);
      } catch {
        return val;
      }
    };
    const isFileUrl = (val: any) => {
      if (typeof val !== 'string') return false;
      const trimmed = val.trim();
      if (!trimmed || trimmed.startsWith('data:image/svg+xml')) return false;
      return /^(https?:\/\/|\/)/.test(trimmed);
    };
    const pushFile = (f: any, source: string, uploader: string, timeText: string) => {
      if (!f) return;
      if (typeof f === 'string') {
        if (!isFileUrl(f) || seenUrls.has(f.trim())) return;
        const url = f.trim();
        seenUrls.add(url);
        const fileName = decodeURIComponent(url.split('/').pop()?.split('?')[0] || '表单附件');
        list.push({ fileName, url, source, uploader, timeText });
        return;
      }
      if (typeof f !== 'object') return;
      let url = f.url || f.fileUrl || f.downloadUrl || f.filePath || f.path || f.src || '';
      let fileName = f.name || f.fileName || f.originalName || f.title || '';
      if (!url && f.response) {
        const res = parseMaybeJson(f.response);
        if (typeof res?.data === 'string') url = res.data;
        else if (res?.data?.url) url = res.data.url;
        else if (res?.data?.fileUrl) url = res.data.fileUrl;
        else if (res?.result?.url) url = res.result.url;
        if (!fileName) fileName = res?.data?.name || res?.data?.fileName || res?.result?.name || '';
      }
      if (!url || typeof url !== 'string' || url.startsWith('data:image/svg+xml') || seenUrls.has(url)) return;
      seenUrls.add(url);
      if (!fileName) fileName = decodeURIComponent(url.split('/').pop()?.split('?')[0] || '表单附件');
      list.push({ fileName, url, source, uploader, timeText });
    };
    const hasFileShape = (obj: any) =>
      Boolean(obj && typeof obj === 'object' && (obj.url || obj.fileUrl || obj.downloadUrl || obj.filePath || obj.response));
    const scanFormValue = (val: any, source: string, uploader: string, timeText: string, allowPlainUrl = false, depth = 0) => {
      if (val == null || depth > 8) return;
      const cur = parseMaybeJson(val);
      if (typeof cur === 'string') {
        if (allowPlainUrl) pushFile(cur, source, uploader, timeText);
        return;
      }
      if (Array.isArray(cur)) {
        cur.forEach((item: any) => {
          if (typeof item === 'string') {
            if (allowPlainUrl) pushFile(item, source, uploader, timeText);
          } else if (hasFileShape(item)) {
            pushFile(item, source, uploader, timeText);
          } else if (item && typeof item === 'object') {
            Object.entries(item).forEach(([k, subVal]) =>
              scanFormValue(subVal, source, uploader, timeText, /file|attach|img|image|photo|pic|doc|pdf/i.test(k), depth + 1)
            );
          }
        });
      } else if (hasFileShape(cur)) {
        pushFile(cur, source, uploader, timeText);
      } else if (typeof cur === 'object') {
        Object.entries(cur).forEach(([k, subVal]) =>
          scanFormValue(subVal, source, uploader, timeText, /file|attach|img|image|photo|pic|doc|pdf/i.test(k), depth + 1)
        );
      }
    };
    const scanStructureFields = (nodes: any, source: string, uploader: string, timeText: string, depth = 0) => {
      if (!Array.isArray(nodes) || depth > 10) return;
      nodes.forEach((node: any) => {
        if (!node || typeof node !== 'object') return;
        if ((node.type === 'uploadfile' || node.type === 'uploadimg') && node.options?.defaultValue) {
          scanFormValue(node.options.defaultValue, source, uploader, timeText, true, 0);
        }
        if (Array.isArray(node.list)) scanStructureFields(node.list, source, uploader, timeText, depth + 1);
        if (Array.isArray(node.columns)) scanStructureFields(node.columns, source, uploader, timeText, depth + 1);
        if (Array.isArray(node.rows)) {
          node.rows.forEach((row: any) => {
            if (Array.isArray(row?.columns)) scanStructureFields(row.columns, source, uploader, timeText, depth + 1);
          });
        }
      });
    };

    const applicant = currentDataDetail.value?.createBy || '-';
    const submitTime = formatBeginTime(currentDataDetail.value?.createTime);
    // 兼容业务表单（type=1 提前 return 未写入 localProcessForm）
    const fallbackForm =
      !localProcessForm.value?.formData && currentDataDetail.value?.formContent
        ? parseMaybeJson(currentDataDetail.value.formContent)
        : null;
    const effectiveForm = localProcessForm.value?.formData ? localProcessForm.value : fallbackForm || localProcessForm.value || {};
    // 1. 主表单 & 明细表内上传文件
    const fData = effectiveForm?.formData || {};
    Object.entries(fData).forEach(([k, val]: [string, any]) =>
      scanFormValue(val, '申请表单', applicant, submitTime, /file|attach|img|image|photo|pic|doc|pdf/i.test(k), 0)
    );
    // 兜底：递归扫描结构树（覆盖 table/grid/tabs/collapse 等容器布局内的 uploadfile/uploadimg）
    const structure = effectiveForm?.formStructure || {};
    scanStructureFields(structure?.fields, '申请表单', applicant, submitTime, 0);
    scanStructureFields(structure?.list, '申请表单', applicant, submitTime, 0);
    // 2. 各审批节点附件 & 附加子表单快照附件
    (activeData.value || []).forEach((item: any) => {
      const content = parseMaybeJson(item?.content) || {};
      const t = item?.createTime ? dayjs(Number(item.createTime) || item.createTime).format('YYYY-MM-DD HH:mm:ss') : '-';
      const source = item?.taskName || '审批节点';
      const uploader = item?.createBy || '-';
      const files = content?.fileArgs ?? item?.fileArgs;
      if (files) {
        scanFormValue(files, source, uploader, t, true, 0);
      }
      if (content?.subFormSnapshot) {
        scanFormValue(content.subFormSnapshot, `${source}·补充表单`, uploader, t, false, 0);
      }
    });
    return list;
  });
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
      const { processType } = currentDataDetail.value || {};
      const isSystemForm = processType === 'business' && currentObj.value?.formTemplate?.type === 1;
      if (item == 'launch' || item == 'saveDraft') {
        const isSaveDraftOnly = item === 'saveDraft';
        resubmitLoading.value = true;
        resubmit.value = true;
        let processFormPayload: any;
        if (isSystemForm) {
          const formDataC = await dyVueComponentRef.value.validateForm(!isSaveDraftOnly);
          processFormPayload = { formData: formDataC };
        } else {
          if (!isSaveDraftOnly && EReditorRef.value?.validateLogic) {
            const logicRes = EReditorRef.value.validateLogic();
            if (!logicRes.valid) {
              ElMessage.error(logicRes.messages?.[0] || '表单逻辑校验未通过');
              return;
            }
          }
          if (!isSaveDraftOnly && EReditorRef.value?.validateEnhance) {
            const enhanceRes = await EReditorRef.value.validateEnhance();
            if (!enhanceRes.valid) {
              ElMessage.error(enhanceRes.message || '自定义提交前校验未通过');
              return;
            }
          }
          if (!isSaveDraftOnly) {
            const form = EReditorRef.value?.getSelfFormRef?.();
            if (form?.validate) {
              await form.validate();
            }
          }
          const formData = EReditorRef.value?.getData?.() || {};
          let parsedForm: any = {};
          try {
            parsedForm = cur_processForm_str ? JSON.parse(cur_processForm_str) : {};
          } catch {
            parsedForm = {};
          }
          processFormPayload = { ...parsedForm, formData };
        }
        if (isDraftInstance.value || isSaveDraftOnly) {
          await processLaunchApi({
            processId: currentDataDetail.value?.processId,
            instanceId: props.instanceId,
            processName: currentDataDetail.value?.processName,
            title: currentDataDetail.value?.title,
            urgent: currentDataDetail.value?.urgent,
            processForm: JSON.stringify(processFormPayload),
            saveAsDraft: isSaveDraftOnly,
          });
          ElMessage.success(isSaveDraftOnly ? '已暂存至草稿箱' : '提交成功');
        } else {
          await processConsentTaskApi({
            resubmit: true,
            taskId: currentDataDetail.value?.taskId,
            processForm: JSON.stringify(processFormPayload),
          });
        }
        closeDetailEv();
      } else {
        if (isSystemForm) {
          await dyVueComponentRef.value.validateForm();
        } else {
          agreeRejectSaveType.value = item ? item : '';
          await validateDesignForm();
        }
      }
    } catch (error) {
      return;
    } finally {
      resubmit.value = false;
      resubmitLoading.value = false;
    }
  };

  const handleMouseEnter = () => {
    approvedRecordDrawerRef.value.onOpen();
  };

  // 校验表单设计（与发起页一致：逻辑校验 + 自定义提交前校验 + 表单必填校验）
  const validateDesignForm = async () => {
    if (EReditorRef.value?.validateLogic) {
      const logicRes = EReditorRef.value.validateLogic();
      if (!logicRes.valid) {
        ElMessage.error(logicRes.messages?.[0] || '表单逻辑校验未通过');
        return false;
      }
    }
    if (EReditorRef.value?.validateEnhance) {
      const enhanceRes = await EReditorRef.value.validateEnhance();
      if (!enhanceRes.valid) {
        ElMessage.error(enhanceRes.message || '自定义提交前校验未通过');
        return false;
      }
    }
    const form = EReditorRef.value.getSelfFormRef();
    form.validate((valid) => {
      if (!valid) return false;
      if (showNodeSubForm.value) {
        validateAllSubForms((subValid) => {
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
        //收回弹窗：重置 currentType 避免受上次评论/抄送状态残留影响
        currentType.value = '';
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
        currentType.value = '';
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
          const flag = processType === 'business' && currentObj.value?.formTemplate?.type === 1;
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
          if (showNodeSubForm.value) {
            const subForms = visibleSubForms.value.map((sf, idx) => ({
              templateId: sf.id,
              templateName: sf.name,
              formStructure: sf.structure,
              formData: subFormRefs.value[idx]?.getData ? subFormRefs.value[idx].getData() : {},
            }));
            // 多挂载统一走 {subForms:[...]} 新格式（数据域隔离，不做合并）
            currentFormData.value.nodeSubFormData = JSON.stringify({ subForms });
          }
        }
        // 设置当前操作类型
        currentType.value = item;
        // 切换同意或拒绝弹窗的显示状态
        consentOrRefuseVisible.value = !consentOrRefuseVisible.value;
        break;
      // 打开转交审批弹窗
      case 'deliverToReviewVisible':
        currentType.value = '';
        // 切换转交审批弹窗的显示状态
        deliverToReviewVisible.value = !deliverToReviewVisible.value;
        break;
      // 打开减签弹窗
      case 'loseSignVisible':
        currentType.value = '';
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
        // 注入数据源运行时流程上下文：动态选项取数时后端可解析 ${sys.startUserId}（流程发起人）等变量
        setDataSourceRuntimeContext({ processInstanceId: data?.instanceId });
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
        const activeList = Array.isArray(data?.processApprovals) ? data.processApprovals : [];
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
            allowRevocation.value = Boolean(data?.processSetting?.allowRevocation);
          }
          /* 允许转交 允许加减签 允许回退 end */

          /* 这里主要是表单设计的逻辑 start */
          let formContent = null;
          const { processType } = currentDataDetail.value;
          if (processType === 'business') {
            currentObj.value = data;
            if (data?.formTemplate?.type === 1) {
              // 这里包裹获取到流程表单数据
              const formContentObj = JSON.parse(data.formContent);

              dyVueForm.value = {
                ...formContentObj,
                flowFormConfig: data.formConfig ?? [{ label: bt('bpm.k1468'), id: '1', opera: '0' }],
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

          // 字段权限：按字段 id 精确匹配（隐藏字段按 id 递归过滤布局树，不再依赖数组下标，避免字段顺序不一致时误删）
          const permissionMap = new Map();
          (formConfig || []).forEach((item) => {
            if (item && item.id != null) {
              permissionMap.set(String(item.id), item);
            }
          });
          const hiddenIds = new Set();
          permissionMap.forEach((item, id) => {
            if (item.opera === '2') hiddenIds.add(id);
          });
          const editableNow = canActNow.value;
          const applyFieldPermission = (field) => {
            if (!field) return true;
            const matched = permissionMap.get(String(field.id));
            if (!editableNow) {
              field.options = field.options || {};
              field.options.disabled = true;
              return !hiddenIds.has(String(field.id));
            }
            if (!matched) return true;
            if (matched.opera === '2') return false;
            field.opera = matched.opera;
            field.options = field.options || {};
            // '0': 只读 '1': 编辑
            field.options.disabled = ['0', '1'].indexOf(matched.opera) > -1 ? !Number(matched.opera) : false;
            if (matched.required === true && matched.opera === '1') {
              field.options.required = true;
            }
            return true;
          };
          newFields = (newFields || []).filter(applyFieldPermission);
          const filterLayoutNodes = (nodes) => (Array.isArray(nodes) ? nodes : []).filter((node) => {
            if (!node) return false;
            if (node.id != null && hiddenIds.has(String(node.id))) {
              return false;
            }
            ['list', 'rows', 'columns', 'children'].forEach((key) => {
              if (Array.isArray(node[key])) {
                node[key] = filterLayoutNodes(node[key]);
              }
            });
            return true;
          });
          newFieldsList = filterLayoutNodes(newFieldsList);
          cur_formStructure = {
            ...cur_formStructure,
            fields: newFields,
            list: newFieldsList,
          };
          // 加载当前审批节点附加子表单（多挂载：subFormConfigs JSON；兼容旧 actionUrl "templateId:templateName"）
          subFormList.value = [];
          subFormRefs.value = [];
          const subFormCfgs: any[] = [];
          if (data.subFormConfigs) {
            try {
              const parsedCfgs = typeof data.subFormConfigs === 'string' ? JSON.parse(data.subFormConfigs) : data.subFormConfigs;
              if (Array.isArray(parsedCfgs)) subFormCfgs.push(...parsedCfgs);
            } catch (e) {
              console.error('[NodeSubForm] parse subFormConfigs failed:', e);
            }
          }
          if (!subFormCfgs.length && data.actionUrl) {
            const [tplId, tplName] = String(data.actionUrl).split(':');
            if (tplId) subFormCfgs.push({ templateId: tplId, templateName: tplName });
          }
          Promise.all(
            subFormCfgs.map(async (cfg: any) => {
              const tplId = cfg.templateId != null ? String(cfg.templateId) : '';
              if (!tplId) return null;
              const perms = Array.isArray(cfg.fieldPermissions) ? cfg.fieldPermissions : [];
              try {
                const tplRes: any = await formTemplateApi.formTemplateDetailApi(tplId);
                if (tplRes?.content) {
                  const raw = typeof tplRes.content === 'string' ? JSON.parse(tplRes.content) : tplRes.content;
                  const structure = applyFieldPermissions(raw?.formStructure || raw || {}, perms);
                  return {
                    id: tplId,
                    name: cfg.templateName || tplRes.name || '补充表单',
                    structure,
                    requiredOnAgree: Boolean(cfg.requiredOnAgree),
                  };
                }
              } catch (err: any) {
                console.error('[NodeSubForm] load failed:', err);
              }
              return null;
            })
          ).then((loadedSubForms) => {
            subFormList.value = loadedSubForms.filter(Boolean) as any[];
            nextTick(() => {
              subFormList.value.forEach((sf, refIdx) => {
                subFormRefs.value[refIdx]?.setData?.(sf.structure);
              });
            });
          });
          cur_formData = formData;
          // 提取 AI 自动预审信息（流程变量）
          try {
            const fd = formData || {};
            if (fd.aiDecision || fd.aiAdvice) {
              aiReviewInfo.value = {
                decision: fd.aiDecision || '',
                advice: fd.aiAdvice || '',
                riskLevel: fd.aiRiskLevel || '',
                summary: fd.aiSummary || '',
              };
            } else {
              aiReviewInfo.value = null;
            }
          } catch (e) {
            aiReviewInfo.value = null;
          }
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
  const deletingFlow = ref(false);
  const onDeleteFLow = async () => {
    if (deletingFlow.value) return;
    deletingFlow.value = true;
    try {
      await deleteFlow([currentDataDetail.value.instanceId]);
      closeDetailEv();
    } finally {
      deletingFlow.value = false;
    }
  }

  /**
   * 详情页面操作按钮回调
   */
  const closeDetailEv = () => {
    ElMessage({
      message: bt('bpm.k0726'),
      type: 'success',
    });
    setTimeout(() => {
      if (currentType.value === 'review' || currentType.value === 'makeCopy') {
        // 评论按钮，不要刷新左侧的列表，只更新右侧的详情即可
        getTaskDetail();
        return;
      }
      if (isHostedInDrawer.value) {
        emit('success');
        emit('close');
      } else {
        router.back();
      }
    }, 600);
  };

  /** 认领任务 **/
  const claimTaskEv = async () => {
    ElMessageBox.confirm(bt('bpm.k1004'), bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        const data = await processClaimTaskApi(currentDataDetail.value?.taskId);
        if (!data) return;
        closeDetailEv();
      })
      .catch(() => {
      });
  };

  const handleDelete = () => {
    ElMessageBox.confirm(`删除后流程将无法恢复，确定删除流程“${currentDataDetail.value?.processName}”吗？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        const data = await processInstanceRemoveApi(currentDataDetail.value?.instanceId);
        if (!data) return;
        closeDetailEv();
      })
      .catch(() => {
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
    ElMessageBox.confirm(`是否对流程${item.processName} 发起催办？`, bt('bpm.k0700'), {
      confirmButtonText: bt('bpm.k1005'),
      cancelButtonText: bt('bpm.k0293'),
      type: 'warning',
      buttonSize: 'default',
    })
      .then(async () => {
        await progressUrgeApi(currentDataDetail.value?.instanceId);
        ElMessage.success(bt('bpm.k0154'));
      })
      .catch(() => {
        // Handle the cancel action if needed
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
      if(route.query?.instanceId) return
      if (!nValue) return;
      nextTick(() => {
        // getTaskDetail();
      });
    }
  );

  onMounted(() => {
    timerCountdownTimer = setInterval(() => {
      nowTs.value = Date.now();
    }, 1000);
    nextTick(() => {
      getTaskDetail();
    });
  });

  onUnmounted(() => {
    if (timerCountdownTimer) {
      clearInterval(timerCountdownTimer);
      timerCountdownTimer = null;
    }
    // 关闭 teleport 到 body 的 AI 审单抽屉，防止组件卸载后弹层残留遮挡页面
    aiReviewVisible.value = false;
    // 清空数据源运行时流程上下文，避免实例 ID 串页
    clearDataSourceRuntimeContext();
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
            .el-select__wrapper {
              background-color: transparent;
              box-shadow: unset;
            }
            .el-select__suffix {
              display: none;
            }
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
    background: var(--el-bg-color-overlay);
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
