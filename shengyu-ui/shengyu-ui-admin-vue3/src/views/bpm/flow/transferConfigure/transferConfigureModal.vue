<template>
  <BasicModal
    v-bind="$attrs"
    @register="registerModal"
    :title="title"
    :width="800"
    @ok="handleSubmit"
  >
    <BasicForm @register="registerForm" />
  </BasicModal>
</template>

<script lang="ts" setup>
  import { ref, unref } from 'vue';
  import { BasicModal, useModalInner } from '@/components/Modal';
  import { BasicForm, useForm } from '@/components/BpmForm';
  import { formSchema } from './data';
  import { create, update } from './api';
  import { useMessage } from '@/hooks/web/useMessage';

  const { createMessage } = useMessage();
  
  // 标题
  const title = ref('');
  // 是否编辑
  const isUpdate = ref(false);
  // 记录ID
  const recordId = ref<number | null>(null);

  // 注册弹窗
  const [registerModal, { setModalProps, closeModal }] = useModalInner(async (data) => {
    resetFields();
    isUpdate.value = !!data?.isUpdate;
    recordId.value = data?.record?.id || null;
    
    if (unref(isUpdate)) {
      title.value = '编辑审批代理配置';
      // 回填数据
      setFieldsValue({
        ...data.record,
      });
    } else {
      title.value = '新增审批代理配置';
    }
    
    setModalProps({ confirmLoading: false });
  });

  // 注册表单
  const [registerForm, { resetFields, setFieldsValue, validate, getFieldsValue }] = useForm({
    labelWidth: 120,
    schemas: formSchema,
    showActionButtonGroup: false,
    baseColProps: { lg: 12, md: 24 },
  });

  // 提交事件
  async function handleSubmit() {
    try {
      const values = await validate();
      setModalProps({ confirmLoading: true });
      
      let params: any;
      if (unref(isUpdate)) {
        // 编辑
        params = {
          ...values,
          id: recordId.value,
        };
        await update(params);
        createMessage.success('编辑成功');
      } else {
        // 新增
        params = { ...values };
        await create(params);
        createMessage.success('新增成功');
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
