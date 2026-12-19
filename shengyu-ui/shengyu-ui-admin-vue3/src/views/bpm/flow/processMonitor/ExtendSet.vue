<template>
  <ProcessExtendSet
    v-if="isDataReady"
    :process-setting="flowInfo.processSetting"
    :form-structure="formStructure"
  />
</template>
<script setup name="ExtendSet" lang="ts">
import { computed, onMounted, nextTick, ref, watch } from "vue";
import process from "@/api/bpm/process";
import useFlowStore from "@/store/modules/flowMonitor";
import ProcessExtendSet from "@/components/flowComponents/processEditor/ProcessExtendSet.vue";

const flowStore = useFlowStore();

// 保存后端返回的完整 processSetting 原始对象，getData 时在其上做字段覆写，
// 防止生命周期钩子（lifecycleHooks）等未在本页展示的键在保存时被静默丢弃。
const rawProcessSetting = ref<any>({});
const processForm = ref<any>(null);
const isDataReady = ref(false);

const flowInfo = ref<any>({
  oaFlowTodo: {
    allowOaMessage: false,
    oaMessageTemplate: "",
  },
  oaTodoMessage: {
    allowOaMessage: false,
    oaMessageTitle: "",
    oaMessageTemplate: "",
    oaCode: "",
  },
  oaRejectMessage: {
    allowOaMessage: false,
    oaMessageTitle: "",
    oaMessageTemplate: "",
    oaCode: "",
  },
  oaArchiveMessage: {
    allowOaMessage: false,
    oaMessageTitle: "",
    oaMessageTemplate: "",
    oaCode: "",
  },
  oaCcMessage: {
    allowOaMessage: false,
    oaMessageTitle: "",
    oaMessageTemplate: "",
    oaCode: "",
  },
  oaTransferMessage: {
    allowOaMessage: false,
    oaMessageTitle: "",
    oaMessageTemplate: "",
    oaCode: "",
  },
  processSetting: {
    allowRevocation: true,
    allowRevocationNextNode: false,
    allowCcAfterEnd: false,
    allowRevocationDay: true,
    allowUpdateDay: true,
    allowDelegate: true,
    allowBatchOperate: true,
    secondOperatePrompt: true,
    repeatOperateSkip: 3,
    appId: "",
    oaAppId: "",
    oaSysCode: "",
    oaPcRoute: "",
    oaMobileRoute: "",
  },
});

const formStructure = computed(() => {
  const raw = processForm.value;
  if (!raw) return {};
  try {
    const parsed = typeof raw === "string" ? JSON.parse(raw) : raw;
    return parsed?.formStructure || {};
  } catch {
    return {};
  }
});

const validate = () => {
  return new Promise((resolve) => {
    resolve(true);
  });
};

watch(
  () => flowInfo.value,
  () => {
    if (!isDataReady.value) return;
    const dataToSave = getData();
    flowStore.updatePageData("扩展设置", dataToSave);
  },
  { deep: true }
);

const getData = () => {
  // 以完整原始 processSetting 为底，只覆写本页展示和负责的字段，其它键（如 lifecycleHooks）原样保留
  return {
    ...(rawProcessSetting.value || {}),
    ...(flowInfo.value.processSetting.lifecycleHooks
      ? { lifecycleHooks: flowInfo.value.processSetting.lifecycleHooks }
      : {}),
    allowRevocation: flowInfo.value.processSetting.allowRevocation,
    allowRevocationNextNode: flowInfo.value.processSetting.allowRevocationNextNode,
    allowCcAfterEnd: flowInfo.value.processSetting.allowCcAfterEnd,
    allowRevocationDay: flowInfo.value.processSetting.allowRevocationDay,
    allowUpdateDay: flowInfo.value.processSetting.allowUpdateDay,
    allowDelegate: flowInfo.value.processSetting.allowDelegate,
    allowBatchOperate: flowInfo.value.processSetting.allowBatchOperate,
    secondOperatePrompt: flowInfo.value.processSetting.secondOperatePrompt,
    repeatOperateSkip: flowInfo.value.processSetting.repeatOperateSkip,
    oaMessageFlow: {
      appId: flowInfo.value.processSetting.appId,
      oaAppId: flowInfo.value.processSetting.oaAppId,
      oaSysCode: flowInfo.value.processSetting.oaSysCode,
      oaPcRoute: flowInfo.value.processSetting.oaPcRoute,
      oaMobileRoute: flowInfo.value.processSetting.oaMobileRoute,
      oaFlowTodo: flowInfo.value.oaFlowTodo,
      oaTodoMessage: flowInfo.value.oaTodoMessage,
      oaRejectMessage: flowInfo.value.oaRejectMessage,
      oaArchiveMessage: flowInfo.value.oaArchiveMessage,
      oaCcMessage: flowInfo.value.oaCcMessage,
      oaTransferMessage: flowInfo.value.oaTransferMessage,
    },
  };
};

const queryParamsList = async () => {
  await process.getTemplateParam();
};

const SIMPLE_SETTING_KEYS = [
  "allowRevocation",
  "allowRevocationNextNode",
  "allowCcAfterEnd",
  "allowRevocationDay",
  "allowUpdateDay",
  "allowDelegate",
  "allowBatchOperate",
  "secondOperatePrompt",
  "repeatOperateSkip",
];

// 直接设置数据的方法（用于从缓存恢复）
const setData = (data) => {
  if (!data) return;

  rawProcessSetting.value = { ...(rawProcessSetting.value || {}), ...data };

  SIMPLE_SETTING_KEYS.forEach((key) => {
    if (data[key] !== undefined && data[key] !== null) {
      flowInfo.value.processSetting[key] = data[key];
    }
  });
  if (data.lifecycleHooks && typeof data.lifecycleHooks === "object") {
    flowInfo.value.processSetting.lifecycleHooks = data.lifecycleHooks;
  }
  if (flowInfo.value.processSetting.repeatOperateSkip === undefined || flowInfo.value.processSetting.repeatOperateSkip === null) {
    flowInfo.value.processSetting.repeatOperateSkip = 3;
  }

  if (data.oaMessageFlow) {
    const oaFlow = data.oaMessageFlow;

    flowInfo.value.processSetting.appId = oaFlow.appId || "";
    flowInfo.value.processSetting.oaAppId = oaFlow.oaAppId || "";
    flowInfo.value.processSetting.oaSysCode = oaFlow.oaSysCode || "";
    flowInfo.value.processSetting.oaPcRoute = oaFlow.oaPcRoute || "";
    flowInfo.value.processSetting.oaMobileRoute = oaFlow.oaMobileRoute || "";

    flowInfo.value.oaFlowTodo = oaFlow.oaFlowTodo || { allowOaMessage: false, oaMessageTemplate: "" };
    flowInfo.value.oaTodoMessage = oaFlow.oaTodoMessage || { allowOaMessage: false, oaMessageTitle: "", oaMessageTemplate: "", oaCode: "" };
    flowInfo.value.oaRejectMessage = oaFlow.oaRejectMessage || { allowOaMessage: false, oaMessageTitle: "", oaMessageTemplate: "", oaCode: "" };
    flowInfo.value.oaArchiveMessage = oaFlow.oaArchiveMessage || { allowOaMessage: false, oaMessageTitle: "", oaMessageTemplate: "", oaCode: "" };
    flowInfo.value.oaCcMessage = oaFlow.oaCcMessage || { allowOaMessage: false, oaMessageTitle: "", oaMessageTemplate: "", oaCode: "" };
    flowInfo.value.oaTransferMessage = oaFlow.oaTransferMessage || { allowOaMessage: false, oaMessageTitle: "", oaMessageTemplate: "", oaCode: "" };
  }

  isDataReady.value = true;
};

const updateCompInfo = (data) => {
  const cachedData = flowStore.getPageData("扩展设置");

  if (data && data.processForm !== undefined) {
    processForm.value = data.processForm;
  }

  if (data && data.processSetting && Object.keys(rawProcessSetting.value || {}).length === 0) {
    rawProcessSetting.value = JSON.parse(JSON.stringify(data.processSetting));
  }

  if (cachedData) {
    setData(cachedData);
  } else {
    if (data && data.processSetting) {
      flowInfo.value.processSetting = {
        ...flowInfo.value.processSetting,
        ...data.processSetting,
      };

      if (data.processSetting.oaMessageFlow) {
        const oaFlow = data.processSetting.oaMessageFlow;

        flowInfo.value.processSetting.appId = oaFlow.appId || "";
        flowInfo.value.processSetting.oaAppId = oaFlow.oaAppId || "";
        flowInfo.value.processSetting.oaSysCode = oaFlow.oaSysCode || "";
        flowInfo.value.processSetting.oaPcRoute = oaFlow.oaPcRoute || "";
        flowInfo.value.processSetting.oaMobileRoute = oaFlow.oaMobileRoute || "";

        flowInfo.value.oaFlowTodo = oaFlow.oaFlowTodo || flowInfo.value.oaFlowTodo;
        flowInfo.value.oaTodoMessage = oaFlow.oaTodoMessage || flowInfo.value.oaTodoMessage;
        flowInfo.value.oaRejectMessage = oaFlow.oaRejectMessage || flowInfo.value.oaRejectMessage;
        flowInfo.value.oaArchiveMessage = oaFlow.oaArchiveMessage || flowInfo.value.oaArchiveMessage;
        flowInfo.value.oaCcMessage = oaFlow.oaCcMessage || flowInfo.value.oaCcMessage;
        flowInfo.value.oaTransferMessage = oaFlow.oaTransferMessage || flowInfo.value.oaTransferMessage;
      }

      if (flowInfo.value.processSetting.repeatOperateSkip === undefined) {
        flowInfo.value.processSetting.repeatOperateSkip = 3;
      }
    }

    isDataReady.value = true;
    flowStore.updatePageData("扩展设置", getData());
  }
};

onMounted(async () => {
  await nextTick();
  queryParamsList();
  isDataReady.value = true;
});

defineExpose({
  validate,
  getData,
  updateCompInfo,
});
</script>
<style scoped lang="scss"></style>
