<script setup name="FlowDesign" lang="ts">
import { ref, watch } from "vue";
import { ElMessage } from "element-plus";
import useFlowStore from "@/store/modules/flowMonitor";
import { getNodeKey } from "@/utils/workflow";
import { validateProcessModel } from "@/components/flowComponents/scWorkflow/utils/validateModel.js";
import ProcessDesign from "@/components/flowComponents/processEditor/ProcessDesign.vue";

const flowStore = useFlowStore();

const formRef = ref();
const createConfigStart = () => {
  const nodeKey = getNodeKey();
  return {
    nodeName: "发起人",
    nodeKey,
    type: 0,
    nodeAssigneeList: [],
    childNode: {
      nodeName: "结束",
      nodeKey: nodeKey + 1,
      type: -1,
    },
  };
};
const form = ref({
  processConfig: createConfigStart(),
});

// 监听form变化，自动保存到store
watch(
  () => form.value.processConfig,
  (newVal) => {
    flowStore.updatePageData("流程设计", JSON.stringify(newVal));
  },
  { deep: true }
);

const businessForm = ref();
const processForm = ref();

// 接口保存审批流程
const saveDesign = () => {
  const result = JSON.stringify(form.value.processConfig);
  flowStore.updatePageData("流程设计", result);
  return result;
};

const updateCompInfo = (data) => {
  businessForm.value = data?.businessForm;
  const rawForm = data?.formContent || data?.processForm;
  if (typeof rawForm === 'string' && rawForm.trim()) {
    try {
      const parsedForm = JSON.parse(rawForm);
      processForm.value = parsedForm?.formStructure || parsedForm;
    } catch {
      processForm.value = undefined;
    }
  } else {
    processForm.value = rawForm?.formStructure || rawForm;
  }

  const cachedData = flowStore.getPageData("流程设计");
  if (cachedData) {
    try {
      const parsedData = JSON.parse(cachedData);
      form.value = { processConfig: parsedData || createConfigStart() };
    } catch (error) {
      form.value = { processConfig: createConfigStart() };
    }
  } else {
    const _val = JSON.parse(data.modelContent || "{}").nodeConfig;
    form.value = { processConfig: _val || createConfigStart() };
  }
};

const validate = () => {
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

defineExpose({
  formRef,
  saveDesign,
  validate,
  updateCompInfo,
});
</script>

<template>
  <ProcessDesign v-model="form.processConfig" :processForm="processForm" :businessForm="businessForm" />
</template>

<style lang="scss"></style>
