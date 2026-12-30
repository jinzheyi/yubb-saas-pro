<template>
    <el-drawer
        :title="$t('bpm.k0479')"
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
                    <span style="color: #86909c; display: block; margin-bottom: 3px; padding-left: 4px">{{ $t('bpm.k1167') }}</span>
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
                        {{ active.type == 2 ? $t('bpm.k1045') : active.createBy }}
                        </span>
                        <span v-if="active.type === 22">
                        {{ $t('bpm.k0288') }}<el-tooltip :content="$t('ui.clickViewDetail')">
                            <a class="el-button el-button--primary is-link" style="padding-top: 0">
                            ({{ active.content.callProcess.split(':')[1] }})
                            </a>
                        </el-tooltip>
                        </span>
                        <span v-if="active?.content && active?.content?.oaCallProcess">
                        {{ $t('bpm.k0287') }}<el-tooltip :content="$t('ui.clickViewDetail')">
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
                            <FlowNodeAvatar v-for="nodeUser in active.local_nodeUserList" :key="nodeUser.id" :id="nodeUser.id" :name="nodeUser.name" :avatar="nodeUser.avatar || ''" />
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
                            {{ $t('bpm.k0849') }}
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
                    <span class="block pl-1.5 pt-[8px]">{{ $t('bpm.k1054') }}</span>
                </div>
            </el-timeline-item>
        </el-timeline>
    </el-drawer>
    <el-dialog v-model="snapshotVisible" :title="`节点子表单快照：${snapshotTitle}`" width="680px" append-to-body destroy-on-close>
      <div v-for="(sf, sfIdx) in snapshotSubForms" :key="sf.templateId || sfIdx" style="margin-bottom: 16px">
        <div v-if="snapshotSubForms.length > 1" style="font-weight: 600; margin-bottom: 8px; font-size: 14px">
          {{ sf.templateName || `补充表单 ${sfIdx + 1}` }}
        </div>
        <er-form-preview :ref="(el) => setSnapshotPreviewRef(el, sfIdx)" :is-show-complete-button="false" />
      </div>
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
    const raw = String(oaFromUrl || '').trim();
    if (!/^https?:\/\//i.test(raw)) return;
    window.open(raw, '_blank', 'noopener,noreferrer');
  };

const open = ref(false)
const snapshotVisible = ref(false);
const snapshotTitle = ref('');
const snapshotSubForms = ref<any[]>([]);
const snapshotPreviewRefs = ref<any[]>([]);
const setSnapshotPreviewRef = (el: any, idx: number) => {
  if (el) snapshotPreviewRefs.value[idx] = el;
};
const openSubFormSnapshot = (raw: any) => {
  try {
    const parsed = typeof raw === 'string' ? JSON.parse(raw) : raw;
    if (Array.isArray(parsed?.subForms) && parsed.subForms.length > 0) {
      snapshotSubForms.value = parsed.subForms;
      snapshotTitle.value = parsed.subForms.map((s: any) => s.templateName || '补充表单').join(' / ');
    } else if (parsed?.formStructure) {
      snapshotSubForms.value = [parsed];
      snapshotTitle.value = parsed.templateName || '补充表单';
    } else {
      snapshotSubForms.value = [];
      snapshotTitle.value = '补充表单';
    }
    snapshotPreviewRefs.value = [];
    snapshotVisible.value = true;
    nextTick(() => {
      snapshotSubForms.value.forEach((sf: any, idx: number) => {
        if (sf?.formStructure) {
          snapshotPreviewRefs.value[idx]?.setData?.(sf.formStructure, sf.formData || {});
        }
      });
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
