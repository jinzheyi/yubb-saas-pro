<template>
  <!-- 同意 拒绝 弹窗  同意/拒绝审批 -->
  <el-dialog v-model="operaVisibleDialog" class="le-dialog" :title="currentTip + $t('bpm.k0443')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item
        v-if="rejectStart === 3 && currentType === 'reject' && lowSaveFlag"
        :label="$t('bpm.k1462')"
        prop="customRejectStart"
        :rules="[{ required: true, message: $t('bpm.k1301') }]"
      >
        <el-select v-model="form.customRejectStart" :placeholder="$t('bpm.k1301')">
          <el-option :label="$t('bpm.k0694')" :value="1" />
          <el-option :label="$t('bpm.k1358')" :value="2" />
        </el-select>
      </el-form-item>

      <el-form-item
        v-if="rejectStrategy === 3 && currentType === 'reject' && lowSaveFlag"
        :label="currentType === 'reject' ? '驳回节点' : '回退节点'"
        prop="nodeKey"
        :rules="[{ required: true, message: currentType === 'reject' ? '驳回节点' : '回退节点' }]"
      >
        <el-select v-model="form.nodeKey" :placeholder="$t('bpm.k1286')">
          <el-option v-for="item in rollbackOptions" :key="item.nodeKey" :label="item.nodeName" :value="item.nodeKey" />
        </el-select>
      </el-form-item>

      <el-form-item v-if="lowSaveFlag" :label="$t('ui.approvalComment')" prop="content" :rules="[{ required: true, message: $t('bpm.k0464') }]">
        <el-input v-model="form.content" type="textarea" :placeholder="$t('ui.enterContent')" maxlength="200" show-word-limit/>
      </el-form-item>

      <el-form-item v-if="nodeModelsData.length" :label="$t('bpm.k0056')" prop="assigneeMap" :rules="assigneeMapRules">
        <el-timeline>
          <el-timeline-item v-for="(item, index) in nodeModelsData" :key="index" placement="top" :timestamp="item.nodeName">
            <div class="flex">
              <!-- type： 1[审核人]   2[抄送人]   4[条件路由]   5[子流程]  6[延时处理] 7[触发器]   8[并行路由]  9[包容路由]  10[路由分支]-->
              <template v-if="item.type === 1">
                <div v-if="[2, 5].indexOf(item.setType) > -1">
                  <el-tag v-if="item.setType === 5" type="primary">{{ $t(setTypeOptions_config[item.setType]) }}</el-tag>
                  <el-tag v-if="item.setType === 2" type="primary">{{ item.examineLevel === 1 ? $t('bpm.k0987') : `发起人的第${item.examineLevel}级主管` }}</el-tag>
                </div>

                <template v-if="item.setType === 4">
                  <div v-if="(item.nodeCandidate?.type ?? 0) === 1" class="mr-2">
                    <el-tooltip content="添加角色" placement="bottom">
                      <el-button style="width: 32px" @click="selectHandler(item, 3)">
                        <svg-icon style="font-size: 18px" icon-class="flow-group-add" />
                      </el-button>
                    </el-tooltip>
                  </div>

                  <div v-if="(item.nodeCandidate?.type ?? 0) === 0" class="mr-2">
                    <el-tooltip :content="$t('ui.addUser')" placement="bottom">
                      <el-button style="width: 32px" @click="selectHandler(item, 1)">
                        <svg-icon style="font-size: 18px" icon-class="flow-user-add" />
                      </el-button>
                    </el-tooltip>
                  </div>
                </template>
              </template>

              <template v-else>{{ item.nodeName }}</template>

              <div v-if="item.selectMode === 1" class="flex flex-wrap gap-[6px]">
                <FlowNodeAvatar v-for="(childItem, childIndex) in item.nodeAssigneeList" :key="childIndex" :id="childItem.id" :name="childItem.name" :avatar="childItem.avatar || ''" />
              </div>

              <div v-if="item.selectMode !== 1" class="flex flex-wrap gap-[6px]">
                <FlowNodeAvatar v-for="(childItem, childIndex) in item.nodeAssigneeList" :key="childIndex" :name="childItem.name">
                  <template #avatar>
                    <svg-icon icon-class="flow-group" color="#fff" />
                  </template>
                </FlowNodeAvatar>
              </div>
            </div>
          </el-timeline-item>
        </el-timeline>
      </el-form-item>

      <el-form-item v-if="currentType !== 'refuse' && currentType !== 'reject' && lowSaveFlag && buttonLabels && buttonLabels.length > 0" :label="$t('bpm.k0689')" class="reply" style="row-gap: 10px;">
        <el-tag v-for="(label, index) in buttonLabels" :key="index" type="info" class="ml-2 cursor-pointer" @click="appendToApprovalComments(label)">
          {{ label }}
        </el-tag>
      </el-form-item>

      <!-- <el-form-item v-if="currentType === 'reject' && lowSaveFlag" prop="termination">
        <el-checkbox v-model="form.termination" label="终止流程" />
      </el-form-item> -->
      <el-form-item prop="fileArgs" :label="$t('ui.attachment')">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>

      <el-form-item v-if="lowSaveFlag" label="电子签章（可选或按节点策略带出）">
        <div class="flex w-full items-center gap-3 rounded-lg border border-slate-200 bg-slate-50/50 p-2.5">
          <div v-if="form.signatureUrl" class="flex h-14 min-w-[140px] items-center justify-center rounded border border-slate-200 bg-white px-2">
            <img :src="form.signatureUrl" alt="签名" class="max-h-12 max-w-[160px] object-contain" />
          </div>
          <span v-else class="text-xs text-slate-400">未选择签名</span>
          <div class="ml-auto flex items-center gap-2">
            <el-button size="small" @click="openTempSignPad">手写签名</el-button>
            <el-button v-if="form.signatureUrl" size="small" link type="danger" @click="form.signatureUrl = ''">清除</el-button>
          </div>
        </div>
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0997') }}</el-button>
      </span>
    </template>

    <!-- 临时手写签名板 -->
    <el-dialog v-model="signPadVisible" title="手写电子签名" width="520px" append-to-body destroy-on-close>
      <div class="w-full rounded-lg border border-slate-300 bg-white">
        <canvas ref="signCanvasRef" class="h-[190px] w-full cursor-crosshair"></canvas>
      </div>
      <template #footer>
        <el-button @click="clearTempSign">重写</el-button>
        <el-button type="primary" :loading="signSaving" @click="confirmTempSign">确认签名</el-button>
      </template>
    </el-dialog>

    <!--  选择人员/角色-->
    <use-select ref="useSelectRef" v-bind="active_selectOpts" @update:selected="updateActive_assigneeMap"/>
  </el-dialog>
</template>

<script setup>
  import { computed, reactive, watch, toRefs, nextTick, ref } from 'vue';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
  import { nextNodesApi, processConsentTaskApi, processPreviousNodeNameApi, processRejectionTaskApi, processRefuseTaskTaskApi } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
  import { getDictItems } from '@/api/common/api';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import { setTypeOptions_config } from '@/components/flowComponents/scWorkflow/nodes/config';
  import axios from 'axios';
  import SignaturePad from 'signature_pad';
  import { getUploadUrl, getUploadHeaders, parseUploadResponse } from '@/utils/upload';
  import { getMyDefaultSignatureApi } from '@/api/bpm/signature';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    // 弹窗是否显示
    modelValue: {
      type: Boolean,
      default: false,
    },
    // 审核id
    taskId: {
      type: String,
      default: undefined,
    },
    // 审核类型 同意(agree) or 拒绝(reject)
    currentType: {
      type: String,
      default: 'agree',
    },
    // 额外 表单数据
    formData: {
      type: Object,
      default: () => ({}),
    },
    // 拒绝策略
    rejectStrategy: {
      type: Number || undefined,
      default: undefined,
    },
    // 驳回重新审批策略 1-继续往下执行 2-回到上一节点 3-用户自定义
    rejectStart: {
      type: Number || undefined,
      default: undefined,
    },
    instanceId: {
      type: String,
      default: '',
    },
    lowSave: {
      type: String,
      default: '', // '': 展示 'launch': 隐藏
    },
  });
  const buttonLabels = ref([]);
  const form = reactive({
    nodeKey: undefined,
    content: '',
    assigneeMap: null,
    fileArgs: [],
    signatureUrl: '',
  });
  const signPadVisible = ref(false);
  const signSaving = ref(false);
  const signCanvasRef = ref();
  let tempSignPad = null;

  const openTempSignPad = () => {
    signPadVisible.value = true;
    nextTick(() => {
      const canvas = signCanvasRef.value;
      if (!canvas) return;
      const ratio = Math.max(window.devicePixelRatio || 1, 1);
      canvas.width = canvas.offsetWidth * ratio;
      canvas.height = canvas.offsetHeight * ratio;
      canvas.getContext('2d')?.scale(ratio, ratio);
      tempSignPad = new SignaturePad(canvas, { penColor: '#111827' });
    });
  };
  const clearTempSign = () => tempSignPad?.clear();
  const confirmTempSign = async () => {
    if (!tempSignPad || tempSignPad.isEmpty()) {
      ElMessage.warning('请先手写签名');
      return;
    }
    signSaving.value = true;
    try {
      const dataUrl = tempSignPad.toDataURL('image/png');
      const arr = dataUrl.split(',');
      const bstr = atob(arr[1]);
      let n = bstr.length;
      const u8arr = new Uint8Array(n);
      while (n--) u8arr[n] = bstr.charCodeAt(n);
      const fd = new FormData();
      fd.append('file', new File([u8arr], 'approval-sign.png', { type: 'image/png' }));
      const res = await axios.post(getUploadUrl(), fd, { headers: getUploadHeaders() });
      const parsed = parseUploadResponse(res?.data, 'approval-sign.png');
      if (!parsed?.url) throw new Error('签名上传失败');
      form.signatureUrl = parsed.url;
      signPadVisible.value = false;
    } catch (e) {
      ElMessage.error(e?.message || '签名上传失败');
    } finally {
      signSaving.value = false;
    }
  };
  const datas = reactive({
    formRef: null,
    uploadLoading: false,
    rollbackOptions: [],
    btnDisabled: false,
    nodeModelsData: [],
    active_selectOpts: {},
    useSelectRef: null,
    active_assigneeKey: null,
  });
  const { formRef, uploadLoading, rollbackOptions, btnDisabled, nodeModelsData, active_selectOpts, useSelectRef, active_assigneeKey } = toRefs(datas);
  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };

  const operaVisibleDialog = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  const currentTip = computed(() => {
    return props.currentType === 'agree' ? '同意' : props.currentType === 'refuse' ? '拒绝' : '驳回';
  });

  const lowSaveFlag = computed(() => {
    return !Boolean(props.lowSave);
  });

  const clearValidate = () => {};

  // 回退节点列表
  const getProcessPreviousNodeNameApi = async () => {
    const res = await processPreviousNodeNameApi(props.taskId);
    rollbackOptions.value = res || [];
  };

  const appendToApprovalComments = (label) => {
    // form.content += (form.content ? '' : '') + label;

    const currentContent = form.content || '';
    const newContent = currentContent + label;
    
    // 检查总长度是否超过200字符
    if (newContent.length > 200) {
      // 如果超过，只添加剩余可用的字符数
      const remainingChars = 200 - currentContent.length;
      if (remainingChars > 0) {
        form.content = currentContent + label.substring(0, remainingChars);
      }
    } else {
      form.content = newContent;
    }
  };

  const getNextNodesEv = async (params) => {
    const { nodeModels } = await nextNodesApi(params);
    nodeModelsData.value = nodeModels || [];
    /**
	 * "nodeModels": [
            {
                "nodeName": "CEO审批",
                "nodeKey": "flk1720532364452",
                "nodeAssigneeList": [
                    {
                        "id": "0",
                        "name": "CEO"
                    },
										{
                        "id": "1",
                        "name": "CEO1"
                    }
                ],
                "selectMode": 1
            },
        ],
        "nodeType": 1
	 */
  };
  // 下一节点审批人规则
  const assigneeMapRules = computed(() => {
    const _nodes = nodeModelsData.value || [];
    // 发起人自选(setType: 4) 才需要选择下一节点审批人
    if (_nodes.find((v) => v.setType === 4)) {
      return [{ required: true, message: '请选择下一节点审批人' }];
    }
    return [];
  });
  const findNodeByKey = (nodeKey) => {
    return nodeModelsData.value.find((node) => node.nodeKey === nodeKey);
  };

  const validateNodeAssigneeLists = () => {
    const selfSelectNodes = (nodeModelsData.value || []).filter((node) => node.setType === 4);
    return selfSelectNodes.every((node) => node.nodeAssigneeList && node.nodeAssigneeList.length > 0);
  };

  const updateActive_assigneeMap = (assignees) => {
    const _cur = findNodeByKey(active_assigneeKey.value);
    if (_cur) {
      _cur.nodeAssigneeList = assignees;
    }
  };
  const selectHandler = (item, type) => {
    // nodeModelsData.value数组中查找和nodeKey相匹配的对象值
    const foundNode = findNodeByKey(item.nodeKey);

    let config = foundNode ? { assignees: foundNode.nodeAssigneeList, type } : { assignees: [], type };
    if (item.selectMode === 1) {
      config.selectOpts = { maxSelected: 1 };
    }
    // 插入备选列表 candidateAssignees
    config.selectOpts = { ...config.selectOpts, candidateAssignees: foundNode.nodeCandidate?.assignees };

    active_assigneeKey.value = item.nodeKey;
    active_selectOpts.value = config.selectOpts || {};
    nextTick(() => {
      useSelectRef.value.open(type, config.assignees);
    });
  };

  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    const isAgree = props.currentType === 'agree';
    if (isAgree && nodeModelsData.value.length) {
      const areAllAssigneeListsValid = validateNodeAssigneeLists();
      form.assigneeMap = !areAllAssigneeListsValid ? null : nodeModelsData.value;
    }
    const formData = { taskId: props.taskId, ...props.formData, ...form };
    btnDisabled.value = true;
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      let data = null;
      if (isAgree) {
        // 同意
        formData.termination = false;
        const validNodes = nodeModelsData.value.filter(
          (node) => node.setType === 4 && Array.isArray(node.nodeAssigneeList) && node.nodeAssigneeList.length > 0
        );
        if (validNodes.length) {
          formData.assigneeMap = validNodes.reduce((acc, node) => {
            acc[node.nodeKey] = {
              assigneeList: node.nodeAssigneeList,
              type: node.nodeCandidate?.type ?? (node.selectMode === 3 ? 1 : 0),
            };
            return acc;
          }, {}); // 组装成后台需要的格式
        } else {
          formData.assigneeMap = undefined;
        }
        data = await processConsentTaskApi(formData);
      } else if (props.currentType == 'refuse') {
        // 拒绝
        data = await processRefuseTaskTaskApi(formData);
      } else {
        // 驳回
        formData.reason = formData.content;
        data = await processRejectionTaskApi(formData);
      }
      if (!data) {
        ElMessage({
          message: bt('bpm.k0647'),
          type: 'error',
        });
        return;
      }
      $myEmit('successCb');
      closeDialog();
    } catch (err) {
      // 校验或请求失败时在 finally 恢复按钮状态
    } finally {
      btnDisabled.value = false;
    }
  });

  watch(
    () => [props.rejectStrategy, props.taskId, operaVisibleDialog.value],
    ([item, , visible]) => {
      if (visible && item && Number(item) === 3 && props.currentType !== 'agree') {
        getProcessPreviousNodeNameApi();
      }
    },
    {
      immediate: true,
    }
  );

  watch(
    () => operaVisibleDialog.value,
    async (newVal) => {
      if (newVal) {
        if (!form.signatureUrl) {
          getMyDefaultSignatureApi()
            .then((sig) => {
              if (sig?.imageUrl) form.signatureUrl = sig.imageUrl;
            })
            .catch(() => {});
        }
        try {
          const dictList = await getDictItems('bpm_quick_reply');
          buttonLabels.value = Array.isArray(dictList) ? [...dictList].reverse().map((e) => e.label || e.text || e.value).filter(Boolean) : [];
        } catch {
          buttonLabels.value = [];
        }
      }
      
      if (newVal && props.currentType === 'agree') {
        try {
          const t = JSON.parse(props.formData.processForm || '{}')?.formData;
          const _param = {
            instanceId: props.instanceId,
            args: t,
          };
          await getNextNodesEv(_param);
        } catch {
          nodeModelsData.value = [];
        }
      }
    },
    { immediate: true }
  );
</script>

<style scoped lang="scss">
  .example-img-box {
    width: 100% !important;
  }

  .example-img-box .el-form-item__content {
    display: block;
  }
  .reply {
    :deep(.el-form-item__content) {
      row-gap: 10px;
    }
  }
</style>
