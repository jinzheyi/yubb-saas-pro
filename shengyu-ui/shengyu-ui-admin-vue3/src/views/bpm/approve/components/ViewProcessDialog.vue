<template>
  <!-- 查看流程表单 查看 -->
  <el-dialog v-model="localVisible" :fullscreen="isFullscreen" class="le-dialog view-process-dialog local-view-process-dialog" width="80%">
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-medium">{{ processInfo.name }}</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>
    <div class="flow-detail-content">
      <el-tabs v-model="tabName">
        <el-tab-pane v-for="v of tabList" :key="v.value" :label="v.label" :name="v.value" />
      </el-tabs>
      <!-- 审批信息 -->
      <div v-show="tabName === 'ApprovalInfo'" class="scroll-wrap">
        <!-- 表单 -->
        <div v-loading="validateForm.loading" class="form-wrap self-Everright-formEditor">
          <erFormPreview v-show="validateForm.rule.length" ref="EReditorRef" :is-show-complete-button="false" />
          <!--				:file-upload-u-r-i="uploadFileApi"-->
          <LeNoData v-if="!validateForm.rule.length" message="表单无数据" />
        </div>

        <div class="area-divider"></div>

        <!--审批流-->
        <el-timeline style="margin-left: 50px">
          <el-timeline-item v-for="active in activeData" :key="active.id" hollow :timestamp="active.local_timestamp">
            <template #dot>
              <FlowTypeDot :status="active.id ? 0 : 1" :type="active.type" :name="active.createBy" />
            </template>
            <div v-show="active.type === 0" class="timeline-box flex-1">
              <span style="color: #86909c; display: block; margin-bottom: 3px; padding-left: 4px">{{ $t('bpm.k1167') }}</span>
              <div class="flex flex-align-center">
                <div class="timeline-box-user flex-1">
                  <span style="padding-left: 4px">{{ active.createBy }}</span>
                  <div v-if="active.local_content" class="comment">
                    <div class="comment-content">{{ active.local_content }}</div>
                  </div>
                </div>
                <span class="timeline-box-date">{{ formatTimestamp(active.finishTime) }}</span>
              </div>
            </div>

            <div v-show="active.type !== 0" class="timeline-box flex-1">
              <span style="display: block" class="pl-1.5 mb-0">{{ active.taskName }}</span>
              <div class="flex flex-align-center">
                <div class="timeline-box-user flex-1">
                  <span v-if="active.id" class="text-gray-500 pl-1.5">
                    {{ active.createBy }}
                  </span>
                  <span v-if="active.type === 22">
                    发起的子流程<!--<el-tooltip :content="$t('ui.clickViewDetail')">
											<a class="el-button el-button&#45;&#45;primary is-link" @click="lookSubProcess(active)">
												({{ active.content.callProcess.split(':')[1] }})
											</a>
										</el-tooltip>-->
                  </span>
                  <div style="display: flex; gap: 6px; margin-top: 3px">
                    <FlowNodeAvatar v-for="nodeUser in active.local_nodeUserList" :key="nodeUser.id" :id="nodeUser.id" :name="nodeUser.name" :avatar="nodeUser.avatar || ''" />
                    <FlowNodeAvatar v-for="nodeRole in active.local_nodeRoleList" :key="nodeRole.id" :name="nodeRole.name">
                      <template #avatar>
                        <svg-icon icon-class="flow-group" color="#fff" />
                      </template>
                    </FlowNodeAvatar>
                  </div>
                  <div v-if="active.local_content" class="comment">
                    <div class="comment-content">{{ active.local_content }}</div>
                  </div>
                </div>
                <span class="timeline-box-date">{{ formatTimestamp(active.finishTime) }}</span>
              </div>
            </div>
          </el-timeline-item>
        </el-timeline>
      </div>
      <!-- 流程图 -->
      <div v-show="tabName === 'FlowChart'" class="scroll-wrap">
        <div class="tags-desc">
          <!--0: 已执行  1正在执行-->
          <el-tag style="margin-left: 4px" type="success" size="small">{{ $t('ui.executed') }}</el-tag>
          <el-tag style="margin-left: 4px" type="warning" size="small">{{ $t('ui.running') }}</el-tag>
          <el-tag style="margin-left: 4px" type="info" size="small">{{ $t('ui.unexecuted') }}</el-tag>
        </div>
        <ScWorkflow :process-form="localProcessForm" style="overflow-x: auto" :model-value="modelContentConfig" disabled />
      </div>
    </div>
    <template #footer>
      <el-button @click="closeDialog">{{ $t('bpm.k0188') }}</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
  import { computed, nextTick, onMounted, type PropType, reactive, ref, watch } from 'vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import FlowTypeDot from '@/components/flowComponents/Flow/FlowTypeDot.vue';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import ScWorkflow from '@/components/flowComponents/scWorkflow/index.vue';
  import LeNoData from '@/components/flowComponents/NoData.vue';
  import { processTaskApprovalInfo } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { formatTimestamp } from '@/utils/datetime.ts';
  import { package_modelContentConfig } from './config.ts';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import { setDataSourceRuntimeContext, clearDataSourceRuntimeContext } from '@/components/flowComponents/packages/hooks/use-options-source';
import { bt } from '@/utils/bpmI18n'
  const isFullscreen = ref(false);

  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    processInfo: {
      type: Object as PropType<{ name: string; id: string }>,
      default: () => ({}),
    },
  });
  const tabList = [
    {
      label: bt('bpm.k0458'),
      value: 'ApprovalInfo',
    },
    {
      label: bt('bpm.k0888'),
      value: 'FlowChart',
    },
  ];
  const tabName = ref('ApprovalInfo');
  const validateForm = ref({
    rule: [],
    loading: false,
  });
  const EReditorRef = ref();
  const modelContentConfig = ref({});
  const localProcessForm = ref({});
  const activeData = ref([]);

  const $myEmit = defineEmits(['update:modelValue']);

  // 弹窗关闭时清空数据源运行时流程上下文，避免实例 ID 串页
  watch(
    () => props.modelValue,
    (open) => {
      if (!open) clearDataSourceRuntimeContext();
    }
  );

  const queryDetail = () => {
    validateForm.value.loading = true;
    // 注入数据源运行时流程上下文（本弹窗渲染的表单动态选项可解析流程发起人变量）；关闭时清空由下方 watch 处理
    setDataSourceRuntimeContext({ processInstanceId: props.processInfo?.instanceId });
    processTaskApprovalInfo({ instanceId: props.processInfo.instanceId })
      .then((data: any) => {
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
          const modelContent = JSON.parse(data?.modelContent || '{}');
          const modelContent_config = modelContent.nodeConfig; // ?? modelContent.childNode
          if (modelContent_config) {
            package_modelContentConfig(modelContent_config, data?.renderNodes || {});
          }
          modelContentConfig.value = modelContent_config || {};
          // 当前form 表单数据字符串
          const cur_processForm_str = data?.formContent || '{}';
          const processForm = JSON.parse(cur_processForm_str);
          const { formStructure, formData } = processForm || {};
          localProcessForm.value = processForm || {};
          const readonlyStructure = formStructure
            ? {
                ...formStructure,
                fields: (formStructure.fields || []).map((f: any) => ({
                  ...f,
                  options: {
                    ...(f.options || {}),
                    disabled: true,
                  },
                })),
              }
            : { fields: [], list: [] };
          validateForm.value.rule = readonlyStructure.fields || [];
          nextTick(() => {
            EReditorRef.value?.setData?.(readonlyStructure, formData || {});
          });
        } catch (e) {
          console.error('解析 modelContent 数据出现问题', e);
          validateForm.value.rule = [];
        }
      })
      .finally(() => {
        validateForm.value.loading = false;
      });
  };
  onMounted(queryDetail);
  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };

  const localVisible = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });
</script>

<style scoped lang="scss">
  .flow-detail-content {
    display: flex;
    flex-direction: column;
    height: 100%;
    overflow: hidden;
    background: var(--el-bg-color);
    //border-radius: 6px;
    flex: auto;
    .scroll-wrap {
      position: relative;
      overflow: hidden;
      overflow-y: auto;
      flex: 1;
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
</style>
<style lang="scss">
  // 全局样式
  .local-view-process-dialog {
    .el-dialog__body {
      height: calc(100vh - 160px);
      padding: 12px 16px;
    }
  }
</style>
