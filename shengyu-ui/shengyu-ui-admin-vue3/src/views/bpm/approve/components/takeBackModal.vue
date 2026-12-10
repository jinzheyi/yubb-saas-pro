<template>
  <!-- 收回弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" title="收回审批" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item label="审批内容" prop="opinion" :rules="[{ required: true, message: '内容不能为空' }]">
        <el-input v-model="form.opinion" type="textarea" placeholder="请输入内容" :maxlength="200" show-word-limit/>
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">取 消</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">确 定</el-button>
      </span>
    </template>
  </el-dialog>
</template>

<script setup>
  import { computed, reactive, ref } from 'vue';
  import { reclaim } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';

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
    opinion: '',
    // attachment: []
  });
  const formRef = ref(null);
  const uploadLoading = ref(false);

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  // 提交
  const submitForm = debounce(() => {
    btnDisabled.value = true;
    const formData = { ...form, taskId: props.taskId, instanceId: props.instanceId };
    formRef.value
      .validate()
      .then(async (valid) => {
        if (valid) {
          let data = null;
        data = await reclaim(formData);
          if (!data) {
            ElMessage({
              message: '执行失败',
              type: 'error',
            });
            return false;
          }
          $myEmit('successCb');
          closeDialog();
          btnDisabled.value = false;
        }
      })
      .catch((err) => {
        btnDisabled.value = false;
      });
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
