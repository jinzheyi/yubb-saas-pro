<!--
 * @Description: 
 * @Author: 
 * @Date: 2025-10-31 11:29:11
-->
<template>
  <div class="flex-column-page-wrap approval-index-wrap pageWrap">
    <ApprovalDetailItem
      v-if="hasQueryData"
      :instanceId="query.instanceId"
      :taskId="query.taskId"
      :instanceState="query.instanceState"
    />
  </div>
</template>

<script setup lang="ts">
import ApprovalDetailItem from "../components/approvalDetailItem.vue";

import { ref, computed, watch } from "vue";
import { useRoute } from "vue-router";

const route = useRoute();
let query = ref<any>({
  instanceId: "",
  taskId: "",
  instanceState: "",
});

watch(
  () => route.query,
  (newQuery) => {
    query.value = { ...newQuery };
  },
  { immediate: true }
); // immediate: true 让它在组件创建时立即执行

const hasQueryData = computed(() => {
  return !!query.value.instanceId;
});
</script>
<style lang="scss" scoped>
.approval-index-wrap {
  flex-direction: row;
  padding-bottom: 10px;
  background: var(--el-bg-color-page);
}
@media (max-width: 750px) {
  .approval-index-wrap {
    flex-direction: column;
    overflow-y: auto;
    :deep(.aside-wrap) {
      margin-bottom: 10px;
      margin-right: 0;
      height: 50%;
      .flow-content {
        width: 100%;
      }
      .trigger-bar {
        display: none;
      }
    }
    :deep(.flow-detail-content) {
      //height: max-content;
      overflow: unset;
      width: 100%;
      .scroll-wrap {
        overflow: auto;
      }
    }
  }
}
</style>
