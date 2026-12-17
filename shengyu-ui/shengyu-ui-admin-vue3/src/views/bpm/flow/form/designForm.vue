<template>
  <el-drawer v-model="visibleDialog" class="le-drawer" :size="isFullscreen ? '100%' : '88%'" @close="handleCancel">
    <template #header>
      <div class="flex flex-pack-justify flex_align-center -my-2 w-full pr-4">
        <div class="flex items-center gap-2">
          <span class="text-[16px] font-semibold text-slate-800">
            表单模板设计：{{ myProps.record?.name || '未命名模板' }}
          </span>
          <FieldHelpTip content="设计并保存后的表单模板，可在「流程管理 -> 创建/编辑流程 -> 表单设计」中一键导入复用，并支持动态数据联动与逻辑控制。" />
        </div>
        <div class="flex items-center gap-2">
          <WindowZoomToggle v-model="isFullscreen" />
          <el-button type="primary" @click="saveDesignEv">保存模板</el-button>
        </div>
      </div>
    </template>
    <div>
      <er-form-editor v-if="myProps.modelValue" ref="EReditorRef" :is-show-i18n="false" :file-upload-u-r-i="uploadFileApi" @listener="handleListener" />
    </div>
  </el-drawer>
</template>

<script setup>
  import { computed, ref, watch, nextTick } from 'vue';
  import { erFormEditor } from '@/components/flowComponents/packages/formEditor';
  import { ElMessage } from 'element-plus';
  import formtemplate from '@/api/bpm/formtemplate';
  import { getUploadUrl } from '@/utils/upload';
  import WindowZoomToggle from '@/components/flowComponents/scWorkflow/components/WindowZoomToggle.vue';
  import FieldHelpTip from '@/components/flowComponents/scWorkflow/components/FieldHelpTip.vue';

  const EReditorRef = ref();
  const isFullscreen = ref(true);
  const uploadFileApi = ref(getUploadUrl());

  // 同步值
  const $myEmit = defineEmits(['update:modelValue', 'successFn']);

  const myProps = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    record: {
      type: Object,
      default: () => {},
    },
  });

  const handleListener = (obj) => {
    if (obj?.type === 'save') {
      saveDesignEv();
    }
  };

  const handleCancel = () => {
    $myEmit('update:modelValue', false);
  };

  const saveDesignEv = async () => {
    const formStructure = EReditorRef.value.getData();
    const fields = formStructure?.fields || [];
    if (!fields.length) {
      return ElMessage({
        message: '请设计您的表单模板内容',
        type: 'error',
      });
    }
    const content = JSON.stringify(formStructure);
    await formtemplate.formTemplateAddOrEditSaveApi({ ...myProps.record, content });
    ElMessage.success('表单模板保存成功');
    handleCancel();
    $myEmit('successFn');
  };

  // computed
  const visibleDialog = computed({
    get() {
      return myProps.modelValue;
    },
    set(val) {
      $myEmit('update:modelValue', val);
    },
  });

  watch(
    () => myProps.modelValue,
    (val) => {
      if (val) {
        nextTick(() => {
          if (myProps.record?.content) {
            const formStructure = JSON.parse(myProps.record.content || '{}');
            EReditorRef.value.setData(formStructure || {});
          }
        });
      }
    }
  );
</script>

<style scoped lang="scss"></style>
