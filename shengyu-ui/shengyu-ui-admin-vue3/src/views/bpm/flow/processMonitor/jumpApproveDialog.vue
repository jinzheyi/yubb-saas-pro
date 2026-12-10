<template>
  <!-- 回退审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" title="流程跳转" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item label="跳转到" prop="nodeKey" :rules="[{ required: true, message: '请选择回退节点' }]">
        <el-select v-model="form.nodeKey" placeholder="请选择跳转节点">
          <el-option v-for="item in rollbackOptions" :key="item.nodeKey" :label="item.nodeName" :value="item.nodeKey" />
        </el-select>
      </el-form-item>
      <el-form-item label="跳转原因" prop="content">
        <el-input v-model="form.content" type="textarea" placeholder="请输入跳转原因" maxlength="64" show-word-limit/>
      </el-form-item>
      <el-form-item v-if="false" prop="attachment" label="附件" class="example-img-box">
        <FileUpload v-model="form.attachment" source="project" return="array" :limit="5" :file-size="10" :accept="['.png', '.jpg']" @success="clearValidate" />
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
  import { computed, onMounted, reactive, ref } from 'vue';
  import FileUpload from '@/components/flowComponents/FileUpload.vue';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
  import { jumpApprove, getApprovedNodes } from './api';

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
    // attachment: []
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

  const submitForm = debounce(() => {
    btnDisabled.value = true;
    const formData = { ...form, taskId: props.taskId };
    formRef.value
      .validate()
      .then(async (valid) => {
        if (valid) {
          const data = await jumpApprove(formData);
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
