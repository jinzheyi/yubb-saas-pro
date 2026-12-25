<template>
  <!-- 回退审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" :title="$t('bpm.k0915')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item :label="$t('bpm.k1326')" prop="nodeKey" :rules="[{ required: true, message: $t('bpm.k1262') }]">
        <el-select v-model="form.nodeKey" :placeholder="$t('bpm.k1293')">
          <el-option v-for="item in rollbackOptions" :key="item.nodeKey" :label="item.nodeName" :value="item.nodeKey" />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('bpm.k1327')" prop="content">
        <el-input v-model="form.content" type="textarea" :placeholder="$t('bpm.k1249')" maxlength="64" show-word-limit/>
      </el-form-item>
      <el-form-item prop="fileArgs" :label="$t('ui.attachment')">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0997') }}</el-button>
      </span>
    </template>
  </el-dialog>
</template>

<script setup>
  import { computed, onMounted, reactive, ref } from 'vue';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
  import { jumpApprove, getApprovedNodes } from './api';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    taskId: {
      type: String,
      default: undefined,
    },
    instanceId: {
      type: String,
      default: undefined,
    },
  });
  const btnDisabled = ref(false);
  const form = reactive({
    nodeKey: '',
    content: '',
    fileArgs: [],
  });
  const formRef = ref(null);
  const uploadLoading = ref(false);
  const rollbackOptions = ref([]);

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  // 获取可跳转的已审批节点
  const fetchApprovedNodes = async () => {
    if (!props.instanceId) return;
    const res = await getApprovedNodes(props.instanceId);
    rollbackOptions.value = res || [];
  };

  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    btnDisabled.value = true;
    const formData = { ...form, taskId: props.taskId };
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      const data = await jumpApprove(formData);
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

  const closeDialog = () => {
    $myEmit('update:modelValue', false);
  };

  const clearValidate = () => {};

  const reviewVisibleDialog = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  onMounted(() => {
    fetchApprovedNodes();
  });
</script>

<style scoped lang="scss">
  .example-img-box {
    width: 100% !important;
  }

  .example-img-box .el-form-item__content {
    display: block;
  }
</style>
