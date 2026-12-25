<template>
  <!-- 评论弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" :title="currentTip + $t('bpm.k0201')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item :label="currentTip" prop="content" :rules="[{ required: true, message: $t('bpm.k0202') }]">
        <el-input v-model="form.content" type="textarea" :placeholder="$t('ui.enterContent')" :maxlength="200" show-word-limit/>
      </el-form-item>
      <!-- <el-form-item v-if="currentType === 'revoke'" prop="termination">
        <el-checkbox v-model="form.termination" label="终止流程" />
      </el-form-item> -->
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
  import { computed, reactive, ref } from 'vue';
  import { processReviewTaskApi, processRevokeTaskApi } from '@/api/bpm/processTask';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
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
    // 审核类型 评论(review) or 撤销(revoke)
    currentType: {
      type: String,
      default: 'review',
    },
  });
  const btnDisabled = ref(false);
  const form = reactive({
    content: '',
    termination: undefined,
    fileArgs: [],
  });
  const formRef = ref(null);
  const uploadLoading = ref(false);

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  // 提交
  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    btnDisabled.value = true;
    const formData = { ...form, taskId: props.taskId, instanceId: props.instanceId };
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      const flag = props.currentType === 'review';
      const data = flag ? await processReviewTaskApi(formData) : await processRevokeTaskApi(formData);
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

  const reviewVisibleDialog = computed({
    get() {
      return props.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  const currentTip = computed(() => {
    return props.currentType === 'review' ? '评论' : '撤销';
  });

  const clearValidate = () => {};
</script>

<style scoped lang="scss">
  .example-img-box {
    width: 100% !important;
  }

  .example-img-box .el-form-item__content {
    display: block;
  }
</style>
