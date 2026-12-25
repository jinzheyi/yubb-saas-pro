<template>
  <BasicModal
    v-bind="$attrs"
    @register="registerModal"
    :title="title"
    :width="800"
    @ok="handleSubmit"
  >
    <el-alert
      type="warning"
      :closable="false"
      show-icon
      class="mb-3"
      :title="$t('bpm.k0873')"
    />
    <BasicForm @register="registerForm" />
    <el-form label-width="120px" class="px-2">
      <el-form-item>
        <template #label>
          <span class="inline-flex items-center gap-1">
            <span>{{ $t('bpm.k0967') }}</span>
            <el-tooltip :content="$t('bpm.k0069')" placement="top">
              <el-icon class="cursor-help text-slate-400"><QuestionFilled /></el-icon>
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="processScopeList"
          multiple
          filterable
          clearable
          collapse-tags
          collapse-tags-tooltip
          :placeholder="$t('bpm.k0980')"
          style="width: 100%"
        >
          <el-option
            v-for="p in processScopeOptions"
            :key="p.value"
            :label="p.label"
            :value="p.value"
          />
        </el-select>
      </el-form-item>
    </el-form>
  </BasicModal>
</template>

<script lang="ts" setup>
  import { ref, unref, nextTick } from 'vue';
  import { QuestionFilled } from '@element-plus/icons-vue';
  import { BasicModal, useModalInner } from '@/components/Modal';
  import { BasicForm, useForm } from '@/components/BpmForm';
  import { formSchema } from './data';
  import { create, update } from './api';
  import bpmProcessApi from '@/api/bpm/process';
  import { useMessage } from '@/hooks/web/useMessage';
import { bt } from '@/utils/bpmI18n'

  const { createMessage } = useMessage();
  
  // 标题
  const title = ref('');
  // 是否编辑
  const isUpdate = ref(false);
  // 记录ID
  const recordId = ref<number | null>(null);
  const processScopeList = ref<string[]>([]);
  const processScopeOptions = ref<Array<{ label: string; value: string }>>([]);

  // 注册弹窗
  const [registerModal, { setModalProps, closeModal }] = useModalInner(async (data) => {
    resetFields();
    isUpdate.value = !!data?.isUpdate;
    recordId.value = data?.record?.id || null;

    try {
      const categories: any = await bpmProcessApi.launchProcessListApi();
      const options: Array<{ label: string; value: string }> = [];
      const seen = new Set<string>();
      (categories || []).forEach((cat: any) => {
        (cat.processList || []).forEach((p: any) => {
          if (p?.processKey && !seen.has(p.processKey)) {
            seen.add(p.processKey);
            options.push({ label: `${p.processName} (${p.processKey})`, value: p.processKey });
          }
        });
      });
      processScopeOptions.value = options;
    } catch {
      processScopeOptions.value = [];
    }

    if (unref(isUpdate)) {
      title.value = '编辑审批代理配置';
      processScopeList.value = data?.record?.processScope
        ? String(data.record.processScope).split(',').map((s: string) => s.trim()).filter(Boolean)
        : [];
      // 回填数据
      setFieldsValue({
        ...data.record,
        userId: data.record?.userId != null ? String(data.record.userId) : '',
        transferId: data.record?.transferId != null ? String(data.record.transferId) : '',
      });
    } else {
      title.value = '新增审批代理配置';
      processScopeList.value = [];
    }

    setModalProps({ confirmLoading: false });
  });

  // 注册表单
  const [registerForm, { resetFields, setFieldsValue, validate, getFieldsValue, updateSchema }] = useForm({
    labelWidth: 120,
    schemas: formSchema,
    showActionButtonGroup: false,
    baseColProps: { lg: 12, md: 24 },
  });

  // 提交事件
  async function handleSubmit() {
    try {
      const values = await validate();
      if (values.userId && values.transferId && String(values.userId) === String(values.transferId)) {
        createMessage.warning(bt('bpm.k1336'));
        return;
      }
      if (values.beginTime && values.endTime) {
        const beginTs = new Date(String(values.beginTime).replace(/-/g, '/')).getTime();
        const endTs = new Date(String(values.endTime).replace(/-/g, '/')).getTime();
        if (!Number.isNaN(beginTs) && !Number.isNaN(endTs) && beginTs >= endTs) {
          createMessage.warning(bt('bpm.k0557'));
          return;
        }
      }
      setModalProps({ confirmLoading: true });
      
      const submitValues = {
        ...values,
        processScope: processScopeList.value.length > 0 ? processScopeList.value.join(',') : '',
      };
      let params: any;
      if (unref(isUpdate)) {
        // 编辑
        params = {
          ...submitValues,
          id: recordId.value,
        };
        await update(params);
        createMessage.success(bt('bpm.k1072'));
      } else {
        // 新增
        params = { ...submitValues };
        await create(params);
        createMessage.success(bt('bpm.k0760'));
      }
      
      closeModal();
      emit('success');
    } catch (error) {
      console.error(error);
    } finally {
      setModalProps({ confirmLoading: false });
    }
  }

  const emit = defineEmits(['success']);
</script>
