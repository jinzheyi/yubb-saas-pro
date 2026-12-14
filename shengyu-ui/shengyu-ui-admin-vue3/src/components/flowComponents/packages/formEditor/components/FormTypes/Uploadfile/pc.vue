<script>
  import { ref, reactive, nextTick, watch, unref } from 'vue';
  import { ElMessage } from 'element-plus';
  import hooks from '@/components/flowComponents/packages/hooks';
  import _ from 'lodash-es';
  import { getUploadHeaders, parseUploadResponse } from '@/utils/upload';
  export default {
    name: 'ErUploadfile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { ref } from 'vue';
  const { t } = hooks.useI18n();
  const props = defineProps(['data', 'params']);
  const fileList = ref(_.cloneDeep(props.data.options.defaultValue));
  const dialogImageUrl = ref(0);
  const dialogVisible = ref(false);
  const element = ref();
  const headers = reactive(getUploadHeaders());
  watch(
    fileList,
    () => {
      const list = unref(fileList).map((e) => {
        const parsed = parseUploadResponse(e.response, e.name);
        if (parsed) {
          return parsed;
        }
        return _.pick(e, ['name', 'url']);
      });
      if (!_.isEqual(list, props.data.options.defaultValue) || !list.length) {
        props.data.options.defaultValue = _.cloneDeep(list);
      }
    },
    {
      immediate: true,
      deep: true,
    }
  );
  watch(
    () => props.data.options.defaultValue,
    (arr) => {
      nextTick(() => {
        const uploadTrigger = element.value?.$el?.querySelector?.('.el-upload--picture-card');
        if (!uploadTrigger) return;
        if (Array.isArray(arr) && arr.length === props.data.options.limit) {
          uploadTrigger.style.display = 'none';
        } else {
          uploadTrigger.style.display = 'inline-flex';
        }
      });
    },
    {
      immediate: true,
      deep: true,
    }
  );
  const handlePictureCardPreview = (uploadFile) => {
    const parsed = parseUploadResponse(uploadFile.response, uploadFile.name);
    const url = parsed ? parsed.url : uploadFile.url;
    dialogImageUrl.value = props.data.options.defaultValue.map((e) => e.url).indexOf(url);
    dialogVisible.value = true;
  };
  const beforeAvatarUpload = (rawFile) => {
    if (rawFile.size > props.params.maxSize) {
      ElMessage({
        message: t('er.validateMsg.fileSize', { size: props.data.options.size }),
        type: 'warning',
      });
      return false;
    }
    return true;
  };
  const handleError = (error) => {
    ElMessage.error(error.toString());
    // ElMessage({
    //   message: 'Warning, this is a warning message.',
    //   type: 'warning',
    // })
  };
</script>
<template>
  <el-upload
    v-bind="params"
    :headers="headers"
    ref="element"
    v-model:file-list="fileList"
    :on-preview="handlePictureCardPreview"
    :before-upload="beforeAvatarUpload"
    :on-error="handleError"
  >
    <el-button type="primary">文件上传</el-button>
  </el-upload>

  <el-image-viewer
    v-if="dialogVisible"
    :initial-index="dialogImageUrl"
    :url-list="data.options.defaultValue.map((e) => e.url)"
    @close="dialogVisible = false"
  />
</template>
