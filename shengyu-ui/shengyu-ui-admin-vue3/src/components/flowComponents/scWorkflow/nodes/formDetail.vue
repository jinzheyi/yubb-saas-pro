<template>
  <el-dialog v-model="visibleDialog" :fullscreen="isFullscreen" append-to-body class="le-dialog formDetail" @close="handleCancel">
    <template #header>
      <div class="flex items-center justify-between pr-6">
        <span class="text-base font-medium">表单详情</span>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>
    <div>
      <er-form-preview ref="EReditorRef" :file-upload-u-r-i="uploadFileApi" :is-show-complete-button="false" />
    </div>
  </el-dialog>
</template>

<script setup>
  import { computed, ref } from 'vue';
  import formTemplate from '@/api/bpm/formtemplate';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import WindowZoomToggle from '../components/WindowZoomToggle.vue';

  const isFullscreen = ref(false);

  // 同步值
  const $myEmit = defineEmits(['update:modelValue']);

  const myProps = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    templateId: {
      type: String,
      default: null,
    },
  });

  import { getUploadUrl } from '@/utils/upload';
  const EReditorRef = ref();
  const uploadFileApi = ref(getUploadUrl());

  const handleCancel = () => {
    $myEmit('update:modelValue', false);
  };

  const getMessageInfoDetail = async () => {
    const { templateId } = myProps;
    const res = await formTemplate.formTemplateDetailApi(templateId);
    const formStructure = JSON.parse(res.content);
    EReditorRef.value.setData(formStructure);
    console.log(res);
  };

  getMessageInfoDetail();

  // computed
  const visibleDialog = computed({
    get() {
      return myProps.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });
</script>

<style lang="scss"></style>
