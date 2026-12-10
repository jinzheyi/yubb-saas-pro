<!--
 * @Description: 
 * @Author: 
 * @Date: 2026-01-19 16:21:12
-->
<template>
  <div>
    <ScWorkflow
      v-model="form.processConfig"
      :processForm="localProcessForm"
      :businessForm="businessForm"
    />
  </div>
</template>
<script setup name="FlowDesign" lang="ts">
import { onMounted, ref, computed, watch } from "vue";
import { ElMessageBox } from "element-plus";

import ScWorkflow from "@/components/flowComponents/scWorkflow/index.vue";
import useFlowStore from "@/store/modules/flowMonitor";
import { storeToRefs } from "pinia";
import { ElMessage } from "element-plus";
import { copyText } from "@/utils";
import { getNodeKey } from "@/utils/workflow";
import MonacoEditor from "@/components/flowComponents/MonacoEditor/index.vue";
const flowStore = useFlowStore();
// const { processForm, businessForm } = storeToRefs(flowStore);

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
let form = ref({
  processConfig: createConfigStart(),
});
const localProcessForm = computed(() => {
  return processForm.value ? JSON.parse(processForm.value) : "";
});

// 监听form变化，自动保存到store
watch(
  () => form.value.processConfig,
  (newVal) => {
    // 数据变化时，自动更新到store
    flowStore.updatePageData("流程设计", JSON.stringify(newVal));
  },
  { deep: true }
);

const businessForm = ref();
const processForm = ref();

// 接口保存审批流程
const saveDesign = () => {
  const result = JSON.stringify(form.value.processConfig);
  // 保存时也更新store
  flowStore.updatePageData("流程设计", result);
  return result;
};

const updateCompInfo = (data) => {
  businessForm.value = data?.businessForm;
  processForm.value = data?.processForm;

  // 检查store中是否有缓存数据
  const cachedData = flowStore.getPageData("流程设计");
  if (cachedData) {
    // 有缓存数据，优先使用缓存
    try {
      const parsedData = JSON.parse(cachedData);
      form.value = { processConfig: parsedData || createConfigStart() };
    } catch (error) {
      // 如果缓存数据不是JSON，直接使用
      form.value = { processConfig: createConfigStart() };
    }
  } else {
    // 没有缓存数据，使用详情数据
    const _val = JSON.parse(data.modelContent || "{}").nodeConfig;
    form.value = { processConfig: _val || createConfigStart() };
  }
};

const validate = () => {
  // 保存表单设计
  // saveDesign();
  // 根据后续的业务需求 调整 validate 的功能
  return new Promise((resolve, reject) => {
    resolve();
  });
};

onMounted(() => {
  // updateCompInfo();
});

defineExpose({
  formRef,
  saveDesign,
  validate,
  updateCompInfo,
});
</script>

<style lang="scss"></style>
