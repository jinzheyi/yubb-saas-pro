<template>
  <!-- 加签审批弹窗 -->
  <el-dialog v-model="reviewVisibleDialog" class="le-dialog" :title="$t('bpm.k0461')" width="700" destroy-on-close :close-on-click-modal="false">
    <el-form ref="formRef" v-loading="uploadLoading" label-position="top" element-loading-text="图片上传中..." :model="form" label-width="80px">
      <el-form-item :label="$t('bpm.k0243')" prop="type" :rules="[{ required: true, message: $t('bpm.k1259'), trigger: 'change' }]">
        <el-radio-group v-model="form.type">
          <el-radio value="9"
            >{{ $t('bpm.k0234') }}
            <el-tooltip effect="dark" :content="$t('bpm.k0369')" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
          <el-radio value="11"
            >{{ $t('bpm.k0337') }}
            <el-tooltip effect="dark" :content="$t('bpm.k0370')" placement="top">
              <el-button text :icon="QuestionFilled" style="padding: 0"/>
            </el-tooltip>
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item :label="$t('bpm.k1063')" prop="userId" :rules="[{ required: true, message: $t('bpm.k1258') }]">
        <div class="flex items-center gap-2 w-full">
          <el-tag v-if="form.userId" closable @close="clearSelectedUser">{{ form.username || form.userId }}</el-tag>
          <el-button type="primary" plain size="small" @click="openUserSelector">
            {{ form.userId ? $t('bpm.k1431') : $t('bpm.k1375') }}
          </el-button>
        </div>
      </el-form-item>
      <el-form-item :label="$t('ui.nodeName')" prop="nodeName" :rules="[{ required: true, message: $t('bpm.k1212') }]">
        <el-input v-model="form.nodeName" :placeholder="$t('bpm.k1248')" maxlength="50" />
      </el-form-item>

      <el-form-item :label="$t('ui.approvalComment')" prop="content">
        <el-input v-model="form.content" type="textarea" :placeholder="$t('ui.enterContent')" maxlength="64" show-word-limit/>
      </el-form-item>
      <el-form-item prop="fileArgs" :label="$t('ui.attachment')">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button type="primary" :loading="btnDisabled" class="dialog-btn" @click="submitForm">{{ $t('bpm.k0997') }}</el-button>
      </span>
    </template>
    <UseSelect ref="useSelectRef" :maxSelected="1" />
  </el-dialog>
</template>

<script setup>
  import { computed, reactive, ref } from 'vue';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import UseSelect from '@/components/flowComponents/scWorkflow/select.vue';
  import { QuestionFilled } from '@element-plus/icons-vue';
  import { processAppendNodeApi } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';
import { bt } from '@/utils/bpmI18n'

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
    content: '',
    userId: '',
    username: '',
    type: '9',
    nodeName: '',
    fileArgs: [],
  });
  const formRef = ref(null);
  const useSelectRef = ref(null);
  const uploadLoading = ref(false);

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  const openUserSelector = () => {
    const selected = form.userId ? [{ id: form.userId, name: form.username }] : [];
    useSelectRef.value?.open(1, selected, (list) => {
      const picked = Array.isArray(list) && list.length ? list[list.length - 1] : null;
      if (picked) {
        form.userId = String(picked.id);
        form.username = picked.name || picked.nickname || picked.realName || picked.username || String(picked.id);
      }
    });
  };

  const clearSelectedUser = () => {
    form.userId = '';
    form.username = '';
  };

  // 加签
  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    btnDisabled.value = true;
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      const formData = { ...form, type: Number(form.type), taskId: props.taskId };
      const data = await processAppendNodeApi(formData);
      if (!data) {
        ElMessage({
          message: bt('bpm.k0647'),
          type: 'error',
        });
        return;
      }
      $myEmit('successCb');
      closeDialog();
    } catch (err) {
      // 校验或请求失败时在 finally 恢复按钮状态
    } finally {
      btnDisabled.value = false;
    }
  }, 300);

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
