<template>
  <el-drawer v-model="visibleDialog" class="le-drawer" :size="isFullscreen ? '100%' : '88%'" @close="handleCancel">
    <template #header>
      <div class="flex flex-pack-justify flex_align-center -my-2 w-full pr-4">
        <div class="flex items-center gap-2">
          <span class="text-[16px] font-semibold text-slate-800">
            表单模板设计：{{ myProps.record?.name || $t('bpm.k0823') }}
          </span>
          <FieldHelpTip :content="$t('bpm.k1164')" />
        </div>
        <div class="flex items-center gap-2">
          <WindowZoomToggle v-model="isFullscreen" />
          <el-button type="primary" @click="saveDesignEv">{{ $t('bpm.k0137') }}</el-button>
        </div>
      </div>
    </template>
    <div class="design-form-body">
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
import { bt } from '@/utils/bpmI18n'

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

  const saving = ref(false);
  const saveDesignEv = async () => {
    if (saving.value) return;
    const formStructure = EReditorRef.value.getData();
    const fields = formStructure?.fields || [];
    if (!fields.length) {
      return ElMessage({
        message: bt('bpm.k1122'),
        type: 'error',
      });
    }
    // 保存前字段校验：明确报出具体字段名与原因，避免只返回 {} 导致提示误导
    const keyOwner = new Map();
    const invalid = [];
    fields.forEach((f, idx) => {
      const key = f?.key || f?.id;
      const label = f?.label || key || `第${idx + 1}个字段`;
      if (!key) {
        invalid.push(`字段「${label}」缺少字段标识`);
        return;
      }
      if (keyOwner.has(key)) {
        invalid.push(`字段「${label}」与「${keyOwner.get(key)}」标识重复（${key}）`);
      } else {
        keyOwner.set(key, label);
      }
    });
    if (invalid.length) {
      return ElMessage({
        message: `表单字段校验未通过：${invalid.slice(0, 5).join('；')}${invalid.length > 5 ? ` 等共 ${invalid.length} 项` : ''}`,
        type: 'error',
        duration: 6000,
        showClose: true,
      });
    }
    const content = JSON.stringify(formStructure);
    saving.value = true;
    try {
      await formtemplate.formTemplateAddOrEditSaveApi({ ...myProps.record, content });
      ElMessage.success(bt('bpm.k1132'));
      handleCancel();
      $myEmit('successFn');
    } finally {
      saving.value = false;
    }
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
            try {
              const formStructure = JSON.parse(myProps.record.content || '{}');
              EReditorRef.value?.setData?.(formStructure || {});
            } catch (e) {
              console.error('[designForm] JSON parse failed:', e);
            }
          }
        });
      }
    }
  );
</script>

<style scoped lang="scss">
  .design-form-body {
    height: 100%;
    overflow: hidden;
  }
</style>
