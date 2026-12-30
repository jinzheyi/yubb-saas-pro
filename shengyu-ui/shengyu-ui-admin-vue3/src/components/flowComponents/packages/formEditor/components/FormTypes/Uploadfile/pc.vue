<script>
  import { ref, reactive, computed, nextTick, watch, unref } from 'vue';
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
  const IMAGE_EXT_RE = /\.(png|jpe?g|gif|webp|bmp|svg|ico)(\?.*)?$/i;
  const fileList = ref(Array.isArray(props.data.options.defaultValue) ? _.cloneDeep(props.data.options.defaultValue) : []);
  const dialogImageUrl = ref(0);
  const previewImageList = ref([]);
  const dialogVisible = ref(false);
  const element = ref();
  const headers = computed(() => ({
    ...getUploadHeaders(),
    ...(props.params?.headers || {}),
  }));
  watch(
    fileList,
    () => {
      const list = (Array.isArray(unref(fileList)) ? unref(fileList) : []).map((e) => {
        const parsed = parseUploadResponse(e.response, e.name);
        if (parsed) {
          return parsed;
        }
        return _.pick(e, ['name', 'url']);
      });
      if (!_.isEqual(list, props.data.options.defaultValue)) {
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
      const normalized = Array.isArray(arr) ? arr : [];
      const currentList = (Array.isArray(unref(fileList)) ? unref(fileList) : []).map((e) => {
        const parsed = parseUploadResponse(e.response, e.name);
        return parsed || _.pick(e, ['name', 'url']);
      });
      if (!_.isEqual(normalized, currentList)) {
        fileList.value = _.cloneDeep(normalized);
      }
      nextTick(() => {
        const uploadTrigger = element.value?.$el?.querySelector?.('.el-upload--picture-card');
        if (!uploadTrigger) return;
        if (normalized.length === props.data.options.limit) {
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
  const isImageFile = (file, url) => {
    const target = String(file?.name || url || '');
    return IMAGE_EXT_RE.test(target) || IMAGE_EXT_RE.test(String(url || ''));
  };
  const handlePictureCardPreview = (uploadFile) => {
    const parsed = parseUploadResponse(uploadFile.response, uploadFile.name);
    const url = parsed ? parsed.url : uploadFile.url;
    if (!url) return;
    if (isImageFile(uploadFile, url)) {
      const allFiles = Array.isArray(props.data.options.defaultValue) ? props.data.options.defaultValue : [];
      const images = allFiles.filter((e) => isImageFile(e, e.url)).map((e) => e.url);
      previewImageList.value = images.length ? images : [url];
      const idx = previewImageList.value.indexOf(url);
      dialogImageUrl.value = idx >= 0 ? idx : 0;
      dialogVisible.value = true;
    } else {
      window.open(url, '_blank');
    }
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
    <el-button type="primary">{{ $t('bpm.k0753') }}</el-button>
  </el-upload>

  <el-image-viewer
    v-if="dialogVisible"
    :initial-index="dialogImageUrl"
    :url-list="previewImageList"
    @close="dialogVisible = false"
  />
</template>
