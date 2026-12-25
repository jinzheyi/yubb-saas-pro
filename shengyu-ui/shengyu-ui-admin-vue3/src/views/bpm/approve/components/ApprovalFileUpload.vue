<template>
  <div class="approval-file-upload">
    <el-upload
      v-model:file-list="fileList"
      multiple
      :action="uploadUrl"
      :headers="uploadHeaders"
      :limit="limit"
      :accept="acceptStr"
      :before-upload="handleBeforeUpload"
      :on-success="handleUploadSuccess"
      :on-remove="handleRemove"
      :on-exceed="handleExceed"
      :on-error="handleUploadError"
    >
      <el-button plain icon="Upload">{{ $t('bpm.k0052') }}</el-button>
      <template #tip>
        <div class="el-upload__tip">
          最多上传 {{ limit }} 个文件，单个不超过 {{ fileSize }}MB
        </div>
      </template>
    </el-upload>
  </div>
</template>

<script setup>
  /**
   * 审批意见附件上传：
   * 直接对接统一上传接口 getUploadUrl()（/infra/file/upload），
   * 解析上传响应并组装为后端审批 DTO 所需的标准 FileArgs: { fileName, fileSize, url, fileType }。
   */
  import { computed, ref, watch } from 'vue';
  import { ElMessage } from 'element-plus';
  import { getUploadUrl, getUploadHeaders, parseUploadResponse } from '@/utils/upload';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    // v-model：FileArgs 数组
    modelValue: {
      type: Array,
      default: () => [],
    },
    limit: {
      type: Number,
      default: 5,
    },
    fileSize: {
      type: Number,
      default: 10,
    },
    accept: {
      type: Array,
      default: () => ['.png', '.jpg', '.jpeg', '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.zip', '.csv'],
    },
  });

  const emit = defineEmits(['update:modelValue']);

  const uploadUrl = computed(() => getUploadUrl());
  const uploadHeaders = computed(() => getUploadHeaders());
  const acceptStr = computed(() => (Array.isArray(props.accept) ? props.accept.join(',') : ''));

  const fileList = ref([]);

  const getFileExt = (name = '') => {
    const idx = name.lastIndexOf('.');
    return idx > -1 ? name.slice(idx + 1).toLowerCase() : '';
  };

  const syncModelValue = () => {
    const result = fileList.value
      .map((item) => {
        if (item._fileArg) return item._fileArg;
        const parsed = item.response ? parseUploadResponse(item.response, item.name) : null;
        const url = parsed?.url || item.url || '';
        const fileName = parsed?.name || item.name || '';
        if (!url) return null;
        return {
          fileName,
          fileSize: Number(item.size ?? item.raw?.size ?? 0) || 0,
          url,
          fileType: item.raw?.type || getFileExt(fileName),
        };
      })
      .filter(Boolean);
    emit('update:modelValue', result);
  };

  // 外部清空（如打开新单据）或回显时同步内部文件列表
  watch(
    () => props.modelValue,
    (val) => {
      if (!val || val.length === 0) {
        if (fileList.value.length > 0) {
          fileList.value = [];
        }
        return;
      }
      if (fileList.value.length === 0 && Array.isArray(val)) {
        fileList.value = val.map((item, index) => ({
          uid: Date.now() + index,
          name: item.fileName || item.name || '附件',
          url: item.url || '',
          size: Number(item.fileSize ?? item.size ?? 0) || 0,
          status: 'success',
          _fileArg: {
            fileName: item.fileName || item.name || '附件',
            fileSize: Number(item.fileSize ?? item.size ?? 0) || 0,
            url: item.url || '',
            fileType: item.fileType || getFileExt(item.fileName || item.name || ''),
          },
        }));
      }
    },
    { immediate: true }
  );

  const handleBeforeUpload = (rawFile) => {
    if (Array.isArray(props.accept) && props.accept.length > 0) {
      const lowerName = (rawFile.name || '').toLowerCase();
      const ext = lowerName.includes('.') ? lowerName.slice(lowerName.lastIndexOf('.')) : '';
      const valid = props.accept.some((type) => {
        const t = String(type).toLowerCase();
        return (rawFile.type && rawFile.type.toLowerCase().includes(t)) || (ext && ext === t);
      });
      if (!valid) {
        ElMessage.error(`文件格式不正确，请上传 ${props.accept.join('/')} 格式文件`);
        return false;
      }
    }
    if (props.fileSize && rawFile.size / 1024 / 1024 > props.fileSize) {
      ElMessage.error(`上传文件大小不能超过 ${props.fileSize}MB`);
      return false;
    }
    return true;
  };

  const handleUploadSuccess = (response, uploadFile) => {
    const parsed = parseUploadResponse(response, uploadFile?.name);
    if (!parsed || !parsed.url) {
      ElMessage.error(response?.msg || '文件上传失败');
      fileList.value = fileList.value.filter((f) => f.uid !== uploadFile?.uid);
      syncModelValue();
      return;
    }
    uploadFile.url = parsed.url;
    uploadFile.name = parsed.name;
    uploadFile._fileArg = {
      fileName: parsed.name,
      fileSize: Number(uploadFile.size ?? uploadFile.raw?.size ?? 0) || 0,
      url: parsed.url,
      fileType: uploadFile.raw?.type || getFileExt(parsed.name),
    };
    syncModelValue();
  };

  const handleRemove = () => {
    syncModelValue();
  };

  const handleExceed = () => {
    ElMessage.error(`上传文件数量不能超过 ${props.limit} 个`);
  };

  const handleUploadError = () => {
    ElMessage.error(bt('bpm.k0754'));
  };
</script>

<style scoped lang="scss">
  .approval-file-upload {
    width: 100%;
  }
</style>
