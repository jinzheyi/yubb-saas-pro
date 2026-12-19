<template>
  <div class="approval-file-upload">
    <FileUpload
      :model-value="fileIds"
      source="project"
      return="array"
      :limit="limit"
      :file-size="fileSize"
      :accept="accept"
      @update:model-value="handleIdsChange"
      @success="clearValidate"
    />
  </div>
</template>

<script setup>
  /**
   * 审批意见附件上传：
   * 底层 FileUpload 只回传文件 ID，而后端审批 DTO 的 fileArgs 需要 { fileName, fileSize, url, fileType }。
   * 这里在文件 ID 变化时批量查询文件地址并组装为标准 FileArgs，供审批/驳回/转交/加签/跳转等弹窗统一使用。
   */
  import { ref, watch } from 'vue';
  import FileUpload from '@/components/flowComponents/FileUpload.vue';
  import files from '@/api/bpm/common/files';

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

  const fileIds = ref([]);

  // 外部清空（如打开新单据）时同步重置内部文件 ID，避免残留上一次上传
  watch(
    () => props.modelValue,
    (val) => {
      if ((!val || val.length === 0) && fileIds.value.length > 0) {
        fileIds.value = [];
      }
    }
  );

  const clearValidate = () => {};

  const resolveFileArgs = async (ids) => {
    if (!ids.length) return [];
    const res = await files.batchGetUrlApi({ fileIdList: ids });
    const rows = Array.isArray(res) ? res : res?.data || [];
    const byId = new Map((Array.isArray(rows) ? rows : []).map((row) => [String(row.id), row]));
    return ids
      .map((id) => {
        const row = byId.get(String(id)) || {};
        const fileName = row.name || row.fileName || '';
        const ext = fileName && fileName.includes('.') ? fileName.slice(fileName.lastIndexOf('.') + 1) : '';
        return {
          fileName,
          fileSize: Number(row.size ?? row.fileSize ?? 0) || 0,
          url: row.url || '',
          fileType: row.fileType || ext,
        };
      })
      .filter((item) => item.url || item.fileName);
  };

  const handleIdsChange = async (ids) => {
    const nextIds = Array.isArray(ids) ? ids : [];
    fileIds.value = nextIds;
    if (!nextIds.length) {
      emit('update:modelValue', []);
      return;
    }
    try {
      const list = await resolveFileArgs(nextIds);
      emit('update:modelValue', list);
    } catch (e) {
      emit('update:modelValue', []);
    }
  };
</script>

<style scoped lang="scss">
  .approval-file-upload {
    width: 100%;
  }
</style>
