<script>
  import { ref, reactive, nextTick, watch, unref } from 'vue';
  import { ElMessage } from 'element-plus';
  import hooks from '@/components/flowComponents/packages/hooks';
  import _ from 'lodash-es';
  import { getToken } from '@/utils/auth';
  export default {
    name: 'ErUploadfile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { ref } from 'vue';
  const { VITE_APP_BASE_API } = import.meta.env;
  const downloadFileApi = ref(`${VITE_APP_BASE_API}/v1/oss/download?objectName=`);
  const { t } = hooks.useI18n();
  const props = defineProps(['data', 'params']);
  const fileList = ref(_.cloneDeep(props.data.options.defaultValue));
  const dialogImageUrl = ref(0);
  const dialogVisible = ref(false);
  const element = ref();
  const headers = reactive({
    'X-Access-Token': getToken(),
  });
  watch(
    fileList,
    (arr) => {
      const list = unref(fileList).map((e) => {
        let result = {};
        if (e.response && e.response.result) {
          console.log(e.response);

          const { url, fileName } = e.response.result;
          result = { name: fileName, url: url };
        } else {
          result = _.pick(e, ['name', 'url']);
        }
        return result;
      });
      if (!_.isEqual(list, arr) || !list.length) {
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
        if (arr.length === props.data.options.limit) {
          element.value.$el.querySelector('.el-upload--picture-card').style.display = 'none';
        } else {
          element.value.$el.querySelector('.el-upload--picture-card').style.display = 'inline-flex';
        }
      });
    },
    {
      immediate: true,
      deep: true,
    }
  );
  const handlePictureCardPreview = (uploadFile) => {
    // const url = uploadFile.response ? uploadFile.response.data[0].url : uploadFile.url
    console.log(uploadFile.response);
    const url = uploadFile.response && uploadFile.response.result ? uploadFile.response.result.url : uploadFile.url;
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
