<script setup name="FlowDesign">
  import { computed, onMounted, ref } from 'vue';
  import { ElMessage } from 'element-plus';
  import { storeToRefs } from 'pinia';
  import useFlowStore from '@/store/modules/flow';
  import { getNodeKey } from '@/utils/workflow';
  import { validateProcessModel } from '@/components/flowComponents/scWorkflow/utils/validateModel.js';
  import ProcessDesign from '@/components/flowComponents/processEditor/ProcessDesign.vue';

  const flowStore = useFlowStore();
  const { modelContent, processForm, businessForm } = storeToRefs(flowStore);

  const formRef = ref();
  const createConfigStart = () => {
    const nodeKey = getNodeKey();
    return {
      nodeName: '发起人',
      nodeKey,
      type: 0,
      nodeAssigneeList: [],
      childNode: {
        nodeName: '结束',
        nodeKey: nodeKey + 1,
        type: -1,
      },
    };
  };
  const form = ref({
    processConfig: createConfigStart(),
  });

  const localProcessForm = computed(() => {
    if (!processForm.value) return {};
    try {
      return typeof processForm.value === 'string' ? JSON.parse(processForm.value) : processForm.value;
    } catch {
      return {};
    }
  });

  // 接口保存审批流程
  const saveDesign = () => {
    modelContent.value = JSON.stringify(form.value.processConfig);
  };

  const updateCompInfo = () => {
    const _val = JSON.parse(modelContent.value || null);
    form.value = Object.assign({ processConfig: _val || createConfigStart() }, {});
  };

  const validate = () => {
    // 保存流程设计并做发布前校验（与后端模型校验规则对齐，错误信息带节点名称，运维可直接定位）
    saveDesign();
    const errors = validateProcessModel(form.value.processConfig);
    if (errors.length) {
      ElMessage.error({
        message: `流程设计校验未通过：\n${errors.slice(0, 5).join('；')}${errors.length > 5 ? ` 等共 ${errors.length} 项` : ''}`,
        duration: 6000,
        showClose: true,
      });
      return Promise.reject(errors);
    }
    return Promise.resolve();
  };

  onMounted(() => {
    updateCompInfo();
  });

  defineExpose({
    formRef,
    saveDesign,
    validate,
    updateCompInfo,
  });
</script>

<template>
  <ProcessDesign
    v-model="form.processConfig"
    :processForm="localProcessForm"
    :businessForm="businessForm"
    allow-json-import
  />
</template>

<style lang="scss"></style>
