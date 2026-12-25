<template>
  <!-- 减签审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" :title="$t('bpm.k0460')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item :label="$t('bpm.k1062')" prop="review" :rules="[{ required: true, message: $t('bpm.k1256') }]">
        <el-select v-model="form.deliverTo" :placeholder="$t('bpm.k1256')">
          <el-option v-for="item in options" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('ui.approvalComment')" prop="review">
        <el-input v-model="form.review" type="textarea" :placeholder="$t('ui.enterContent')" maxlength="64" show-word-limit/>
      </el-form-item>
      <el-form-item prop="attachment" :label="$t('ui.attachment')" class="example-img-box">
        <!--'.docx', '.doc', '.pptx', '.ppt', '.xlsx', '.xls', '.zip', '.csv', '.pdf', '.png', '.jpg'  因前端不支持图片以外格式,所以注释 -->
        <FileUpload v-model="form.attachment" source="project" return="array" :limit="5" :file-size="10" :accept="['.png', '.jpg']" @success="clearValidate" />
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
  import FileUpload from '@/components/flowComponents/FileUpload.vue';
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
  });
  const btnDisabled = ref(false);
  const form = reactive({
    deliverTo: '',
    review: '',
    attachment: [],
  });
  const formRef = ref(null);
  const uploadLoading = ref(false);
  const options = [
    {
      value: 'Option1',
      label: 'Option1',
    },
    {
      value: 'Option2',
      label: 'Option2',
    },
    {
      value: 'Option3',
      label: 'Option3',
    },
    {
      value: 'Option4',
      label: 'Option4',
    },
    {
      value: 'Option5',
      label: 'Option5',
    },
  ];

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  const submitForm = debounce(() => {
    btnDisabled.value = true;
    const formData = { ...form };
    formRef.value
      .validate()
      .then((valid) => {
        if (valid) {
          $myEmit('successCb', formData);
          closeDialog();
          btnDisabled.value = false;
        }
      })
      .catch((err) => {
        console.error('挂起订单表单拦截', err);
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
