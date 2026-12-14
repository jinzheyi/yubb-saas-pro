<template>
    <el-drawer
        title="审批记录"
        direction="rtl"
        :with-header="true"
        :show-close="false"
        v-model="open"
        size="480px"
        @close="onClose"
    >
       <el-timeline style="margin-left: 50px">
            <el-timeline-item v-for="active in activeData" :key="active.id" class="z-0" hollow :timestamp="active.local_timestamp">
                <template #dot>
                    <FlowTypeDot :status="active.id ? 0 : 1" :type="active.type" :name="active.createBy" />
                </template>

                <div v-show="active.type === 0" class="timeline-box flex-1">
                    <span style="color: #86909c; display: block; margin-bottom: 3px; padding-left: 4px">评论</span>
                    <div class="flex flex-align-center">
                    <div class="timeline-box-user flex-1">
                        <span style="padding-left: 4px">{{ active.createBy }}</span>
                        <div v-if="active.local_content" class="comment">
                        <div class="comment-content">{{ active.local_content }}</div>
                        </div>
                    </div>
                    <span class="timeline-box-date">{{ formatTimestamp(active.finishTime) }}</span>
                    </div>
                </div>

                <div v-show="active.type !== 0" class="timeline-box flex-1">
                    <span style="display: block" class="pl-1.5 mb-0">{{ active.type == 2 ? '' : active.taskName }}</span>
                    <div class="flex flex-align-center">
                    <div class="timeline-box-user flex-1">
                        <span v-if="active.id" class="text-gray-500 pl-1.5">
                        {{ active.type == 2 ? '系统自动抄送' : active.createBy }}
                        </span>
                        <span v-if="active.type === 22">
                        发起的子流程<el-tooltip content="点击查看详情">
                            <a class="el-button el-button--primary is-link" style="padding-top: 0">
                            ({{ active.content.callProcess.split(':')[1] }})
                            </a>
                        </el-tooltip>
                        </span>
                        <span v-if="active?.content && active?.content?.oaCallProcess">
                        发起的OA流程<el-tooltip content="点击查看详情">
                            <a
                            class="el-button el-button--primary is-link"
                            style="padding-top: 0"
                            @click="lookOaSubProcess(active.content.oaCallProcess.oaFromUrl)"
                            >
                            ({{ active.content.oaCallProcess.requestName }})
                            </a>
                        </el-tooltip>
                        </span>

                        <div class="mt-[3px] flex flex-wrap gap-[6px]">
                            <FlowNodeAvatar v-for="nodeUser in active.local_nodeUserList" :key="nodeUser.id" :name="nodeUser.name" />
                            <FlowNodeAvatar v-for="nodeRole in active.local_nodeRoleList" :key="nodeRole.id" :name="nodeRole.name">
                                <template #avatar>
                                    <svg-icon icon-class="flow-group" color="#fff" />
                                </template>
                            </FlowNodeAvatar>
                            </div>
                            <div v-if="active.local_content" class="comment">
                            <div class="comment-content">{{ active.local_content }}</div>
                        </div>
                        <div v-if="active?.content?.subFormSnapshot" class="mt-1.5">
                          <el-link type="primary" :underline="false" @click="openSubFormSnapshot(active.content.subFormSnapshot)">
                            查看节点子表单快照
                          </el-link>
                        </div>
                    </div>
                    <span class="timeline-box-date">{{ formatTimestamp(active.finishTime) }}</span>
                    </div>
                </div>
            </el-timeline-item>
            <!-- 审批中:0, 暂存待审:-1 => 没有结束节点 -->
            <el-timeline-item v-if="currentTaskRow?.instanceState && ![0, -1].includes(currentTaskRow?.instanceState)" class="z-0" hollow>
                <template #dot>
                    <el-avatar class="relative top-[-5px] left-[-13px]" :size="36" color="#1989fa" style="background-color: #1989fa">
                        <svg-icon color="#FFF" style="font-size: 20px" icon-class="lock" class-name="svg-icon" />
                    </el-avatar>
                </template>
                <div class="timeline-box flex-1">
                    <span class="block pl-1.5 pt-[8px]">结束</span>
                </div>
            </el-timeline-item>
        </el-timeline>
    </el-drawer>
    <el-dialog v-model="snapshotVisible" :title="`节点子表单快照：${snapshotTitle}`" width="680px" append-to-body destroy-on-close>
      <er-form-preview ref="snapshotPreviewRef" :is-show-complete-button="false" />
    </el-dialog>
</template>
<script setup lang="ts">
import { ref, nextTick } from 'vue';
import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
import { formatTimestamp } from '@/utils/datetime';
import { storeToRefs } from 'pinia';
import useTaskProcessStore from '@/store/modules/taskProcess';
import FlowTypeDot from '@/components/flowComponents/Flow/FlowTypeDot.vue';
import FlowNodeAvatar from '@/components/flowComponents/Flow/FlowNodeAvatar.vue';
const props = defineProps({
    activeData: {
        type: Array<any>,
        default: () => {
            return []
        }
    }
})
const taskProcessInfo = useTaskProcessStore();
const { currentTaskRow } = storeToRefs(taskProcessInfo);

const lookOaSubProcess = (oaFromUrl) => {
    window.open(oaFromUrl);
  };

const open = ref(false)
const snapshotVisible = ref(false);
const snapshotTitle = ref('');
const snapshotPreviewRef = ref();
const openSubFormSnapshot = (raw: any) => {
  try {
    const parsed = typeof raw === 'string' ? JSON.parse(raw) : raw;
    snapshotTitle.value = parsed.templateName || '补充表单';
    snapshotVisible.value = true;
    nextTick(() => {
      if (parsed.formStructure) {
        snapshotPreviewRef.value?.setData?.(parsed.formStructure, parsed.formData || {});
      }
    });
  } catch (e) {
    console.error('[SubFormSnapshot] parse failed:', e);
  }
};
const onClose = () => {
    open.value = false
}

const onOpen = () => {
    open.value = true
}
defineExpose({
    onClose,
    onOpen
})
</script>
<style lang="less" scoped>
    .comment-content {
        word-break: break-all;
    }
</style>
