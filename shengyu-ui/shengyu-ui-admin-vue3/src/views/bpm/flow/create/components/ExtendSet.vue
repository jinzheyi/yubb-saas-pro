<template>
  <ProcessExtendSet
    v-if="isDataReady"
    :process-setting="flowInfo.processSetting"
    :form-structure="flowFormStructure"
  />
</template>
<script setup name="ExtendSet">
  import { onMounted, nextTick, ref, computed } from 'vue';
  import useFlowStore from '@/store/modules/flow';
  import process from '@/api/bpm/process';
  import ProcessExtendSet from '@/components/flowComponents/processEditor/ProcessExtendSet.vue';

  const flowInfo = useFlowStore();
  if (!flowInfo.processSetting) {
    flowInfo.processSetting = {};
  }
  if (!flowInfo.processSetting.repeatOperateSkip) {
    flowInfo.processSetting.repeatOperateSkip = 3;
  }
  const ensureLifecycleHooks = () => {
    if (!flowInfo.processSetting) {
      flowInfo.processSetting = {};
    }
    if (!flowInfo.processSetting.lifecycleHooks) {
      flowInfo.processSetting.lifecycleHooks = {
        beforeSubmit: [],
        onStart: [],
        onApproveEnd: [],
        onTerminate: [],
      };
    }
    return flowInfo.processSetting.lifecycleHooks;
  };
  ensureLifecycleHooks();
  const flowFormStructure = computed(() => {
    const raw = flowInfo.processForm;
    if (!raw) return {};
    if (typeof raw === 'string') {
      try {
        return JSON.parse(raw)?.formStructure || {};
      } catch {
        return {};
      }
    }
    return raw?.formStructure || {};
  });
  const isDataReady = ref(false);

  const validate = () => {
    return new Promise((resolve) => {
      resolve(true);
    });
  };

  const queryParamsList = async () => {
    await process.getTemplateParam();
  };

  onMounted(async () => {
    flowInfo.ensureDataStructure?.();
    await nextTick();
    queryParamsList();
    isDataReady.value = true;
  });
  defineExpose({
    validate,
  });
</script>
<style scoped lang="scss"></style>
