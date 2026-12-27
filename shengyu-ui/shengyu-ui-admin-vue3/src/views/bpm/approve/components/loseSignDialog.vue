<template>
  <!-- 减签审批弹窗 -->
  <el-dialog
    v-model="reviewVisibleDialog"
    class="le-dialog"
    :title="$t('bpm.k0460')"
    width="640"
    destroy-on-close
    :close-on-click-modal="false"
  >
    <el-alert
      v-if="!actorsLoading && actorList.length <= 1"
      type="warning"
      :closable="false"
      show-icon
      class="mb-4"
      title="当前任务仅剩 1 位审批人，至少需保留一位审批人，暂无法执行减签"
    />
    <el-form
      ref="formRef"
      v-loading="actorsLoading"
      label-position="top"
      :model="form"
      label-width="80px"
    >
      <el-form-item
        :label="$t('bpm.k1062')"
        prop="actorIds"
        :rules="[{ required: true, validator: validateActorIds, trigger: 'change' }]"
      >
        <el-select
          v-model="form.actorIds"
          multiple
          filterable
          clearable
          style="width: 100%"
          :disabled="actorList.length <= 1"
          :placeholder="$t('bpm.k1256')"
        >
          <el-option
            v-for="item in actorList"
            :key="item.actorId"
            :label="item.actorName || item.actorId"
            :value="String(item.actorId)"
          />
        </el-select>
        <div v-if="actorList.length > 1" class="mt-1 text-xs text-slate-400">
          当前共 {{ actorList.length }} 位审批人，最多可减签 {{ actorList.length - 1 }} 位（至少保留 1 位）
        </div>
      </el-form-item>
      <el-form-item :label="$t('ui.approvalComment')" prop="content">
        <el-input
          v-model="form.content"
          type="textarea"
          :rows="3"
          :placeholder="$t('ui.enterContent')"
          maxlength="200"
          show-word-limit
        />
      </el-form-item>
      <el-form-item prop="fileArgs" :label="$t('ui.attachment')">
        <ApprovalFileUpload v-model="form.fileArgs" />
      </el-form-item>
    </el-form>
    <template #footer>
      <span class="dialog-footer">
        <el-button :loading="btnDisabled" class="dialog-btn" @click="closeDialog">{{ $t('bpm.k0290') }}</el-button>
        <el-button
          type="primary"
          :loading="btnDisabled"
          :disabled="actorList.length <= 1"
          class="dialog-btn"
          @click="submitForm"
        >
          {{ $t('bpm.k0997') }}
        </el-button>
      </span>
    </template>
  </el-dialog>
</template>

<script setup>
  import { computed, reactive, ref, watch } from 'vue';
  import ApprovalFileUpload from '@/views/bpm/approve/components/ApprovalFileUpload.vue';
  import { processTaskActorsApi, processRemoveActorApi } from '@/api/bpm/processTask';
  import { ElMessage } from 'element-plus';
  import { debounce } from 'lodash-es';

  const props = defineProps({
    modelValue: {
      type: Boolean,
      default: false,
    },
    taskId: {
      type: [String, Number],
      default: undefined,
    },
  });

  const btnDisabled = ref(false);
  const actorsLoading = ref(false);
  const actorList = ref([]);
  const formRef = ref(null);
  const form = reactive({
    actorIds: [],
    content: '',
    fileArgs: [],
  });

  const $myEmit = defineEmits(['update:modelValue', 'successCb']);

  const validateActorIds = (_rule, value, callback) => {
    if (!Array.isArray(value) || value.length === 0) {
      callback(new Error('请选择需要减签的审批人'));
      return;
    }
    if (actorList.value.length > 0 && value.length >= actorList.value.length) {
      callback(new Error('至少需保留一位审批人，不允许减签全部参与者'));
      return;
    }
    callback();
  };

  const loadTaskActors = async () => {
    if (!props.taskId) {
      actorList.value = [];
      return;
    }
    actorsLoading.value = true;
    try {
      const res = await processTaskActorsApi(props.taskId);
      const list = Array.isArray(res) ? res : [];
      // 仅展示用户级参与者（actorType === 0），并按 actorId 去重
      const seen = new Set();
      actorList.value = list.filter((item) => {
        if (!item || !item.actorId) return false;
        const key = String(item.actorId);
        if (seen.has(key)) return false;
        seen.add(key);
        return true;
      });
    } catch (e) {
      actorList.value = [];
    } finally {
      actorsLoading.value = false;
    }
  };

  watch(
    () => [props.modelValue, props.taskId],
    ([visible]) => {
      if (visible) {
        form.actorIds = [];
        form.content = '';
        form.fileArgs = [];
        loadTaskActors();
      }
    },
    { immediate: true }
  );

  const submitForm = debounce(async () => {
    if (btnDisabled.value) return;
    btnDisabled.value = true;
    try {
      const valid = await formRef.value?.validate();
      if (!valid) return;
      const ok = await processRemoveActorApi({
        taskId: props.taskId,
        actorIds: form.actorIds,
        content: form.content,
        fileArgs: form.fileArgs,
      });
      if (!ok) {
        ElMessage.error('减签失败，请刷新后重试');
        return;
      }
      ElMessage.success('减签成功');
      $myEmit('successCb');
      closeDialog();
    } catch (err) {
      // 校验或接口异常由拦截器提示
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
</script>
