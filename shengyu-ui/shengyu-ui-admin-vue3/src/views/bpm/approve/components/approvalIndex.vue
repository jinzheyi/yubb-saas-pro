<!--
 * @Description: 
 * @Author: 
 * @Date: 2025-10-31 11:29:11
-->
<template>
  <div class="flex-column-page-wrap approval-index-wrap pageWrap">
    <ApprovedItem :current-task-type="currentTaskType" :hide-quick-launch="hideQuickLaunch" :external-process-name="externalProcessName" v-show="detail" />

    <ApprovedContent :current-task-type="currentTaskType" />
  </div>
</template>

<script setup>
  import ApprovedItem from '../components/approvedItem.vue';
  import ApprovedContent from '../components/approvedContent.vue';

  import { ref, onMounted } from 'vue';
  import { useRoute } from 'vue-router';

  const route = useRoute();
  const detail = ref(true);

  onMounted(() => {
    
    let query = route.query;
    if (query.instanceId) {
      detail.value = false;
    }
  });

  const props = defineProps({
    /**
     * pendingApproval 待审批
     * myApplication 我的申请
     * myReceived 我收到的
     * pendingClaim 认领任务
     * approved 已审批
     */
    currentTaskType: {
      type: String,
      default: '',
    },
    hideQuickLaunch: {
      type: Boolean,
      default: false,
    },
    externalProcessName: {
      type: String,
      default: '',
    },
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
