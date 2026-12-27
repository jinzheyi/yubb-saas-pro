<template>
  <div class="vertical-step-container">
    <div class="title">
      <div class="title-time"> 累积流转时长: {{ totalDuration }}</div>
      <div class="title-content"> {{ title }}</div>
    </div>
    <div v-for="(step, index) in approvalSteps" :key="index" class="step-item" :class="{ 'last-item': index === approvalSteps.length - 1 }">
      <!-- 左侧时间 -->
      <div class="time-column">
        <div class="time">{{ step.time }}</div>
      </div>

      <!-- 中间步骤线和点 -->
      <div class="step-indicator">
        <div class="step-dot" :class="step.typeTone ? `tone-${step.typeTone}` : 'tone-primary'"></div>
        <div class="step-line" v-if="index !== approvalSteps.length - 1"></div>
      </div>

      <!-- 右侧内容 -->
      <div class="content-column">
        <!-- 使用作用域插槽，允许自定义step内容 -->
        <slot name="step-content" :step="step" :index="index" :shouldCustomize="false">
          <!-- 默认内容 -->
          <div class="step-title" v-if="step.type == 2">
            {{$t('bpm.k1044') + step.cc}}
          </div>
          <div class="step-title" v-else>
            {{ step.title == '结束'  ? step.title + ' ' + step.subtitle : step.title ? step.title + ': ' + step.subtitle + ' ' + step.cc : step.subtitle + ' ' + step.cc }}
          </div>
          <div class="step-subtitle">{{ step.title == '结束' ? '' : '审批结果:' }} {{ step.deleteReason }}</div>
          <div class="step-desc">{{ step.title == '结束' ? '' : '审批意见:' }} {{ step.desc }}</div>
          <div class="step-files" v-if="step.subFormSnapshot">
            <span class="step-files-label">{{ $t('bpm.k1110') }}</span>
            <el-link type="primary" :underline="false" @click="openSubForm(step)">
              查看{{ step.subFormName ? `「${step.subFormName}」` : '' }}填报内容
            </el-link>
          </div>
          <div class="step-files" v-if="step.fileArgs && step.fileArgs.length">
            <span class="step-files-label">{{ $t('bpm.k1444') }}</span>
            <a
              v-for="(file, fIdx) in step.fileArgs"
              :key="fIdx"
              class="step-file-link"
              :href="file.url"
              target="_blank"
              rel="noopener noreferrer"
              :title="file.fileName"
            >{{ file.fileName || `附件${fIdx + 1}` }}</a>
          </div>
        </slot>
      </div>
    </div>
    <el-button type="primary" class="goProcessDetails" v-if="showGoProcessDetails" @click="goProcessDetails">{{ $t('bpm.k0914') }}</el-button>

    <el-dialog
      v-model="subFormVisible"
      :title="`节点补充表单${subFormTitle ? '：' + subFormTitle : ''}`"
      width="720px"
      append-to-body
      destroy-on-close
    >
      <template v-if="subFormSnapshots.length">
        <div
          v-for="(snap, sIdx) in subFormSnapshots"
          :key="sIdx"
          class="mb-4 rounded-lg border border-slate-200 p-3"
        >
          <div class="mb-2 flex items-center gap-2 border-b border-slate-100 pb-2">
            <el-tag size="small" type="info">补充表单 {{ sIdx + 1 }}/{{ subFormSnapshots.length }}</el-tag>
            <span class="text-[13px] font-semibold text-slate-700">{{ snap.templateName }}</span>
          </div>
          <div v-if="snap.formStructure" class="subform-snapshot-preview">
            <er-form-preview
              :ref="(el) => setSnapRef(sIdx, el)"
              :is-show-complete-button="false"
              :file-upload-u-r-i="uploadFileApi"
            />
          </div>
          <el-empty v-else :description="$t('bpm.k0423')" :image-size="60" />
        </div>
      </template>
      <el-empty v-else :description="$t('bpm.k0423')" />
    </el-dialog>
  </div>
</template>

<script setup>
  import { defineProps, computed, onMounted, ref, nextTick } from 'vue';
  import { ElMessage } from 'element-plus';
  import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
  import { getUploadUrl } from '@/utils/upload';
  import dayjs from 'dayjs';
  import duration from 'dayjs/plugin/duration';
  import { useRouter } from 'vue-router';
  import { flInstance } from '@/api/common/api';
  import { millisecondsToMinutesAndSeconds } from '@/utils';
  import { formatTimestamp } from '@/utils/datetime';
import { bt } from '@/utils/bpmI18n'
  // 审批动作文案与语义色板由后端 shengyu-core ApprovalActionType 唯一权威枚举通过 typeName / typeTone 自描述下发，
  // 前端不再硬编码 30+ 条 TypeMap，彻底杜绝多端枚举错位。
  const router = useRouter();

  dayjs.extend(duration);

  const props = defineProps({
    steps: {
      type: Array,
      required: true,
      validator: (value) => {
        return value.every((step) => {
          return 'time' in step && 'title' in step;
        });
      },
      default: () => [
        {
          time: '2023-10-01 09:00',
          title: bt('bpm.k0697'),
          subtitle: bt('bpm.k0978'),
          desc: bt('bpm.k0521'),
        },
      ],
    },
    title: {
      type: String,
      default: '审批流程',
    },
    busInstId: {
      type: String,
      default: '',
    },
    showGoProcessDetails: {
      type: Boolean,
      default: true,
    },
  });

  const totalDuration = ref('');
  const uploadFileApi = ref(getUploadUrl());
  const subFormVisible = ref(false);
  const subFormTitle = ref('');
  const subFormSnapshots = ref([]);
  const snapRefs = ref([]);
  const setSnapRef = (idx, el) => {
    if (el) snapRefs.value[idx] = el;
  };

  // 解析子表单快照（兼容多挂载 {subForms:[...]} 与旧单挂载 {templateId,formData}）
  function parseSubFormSnapshotList(snapshot) {
    if (!snapshot) return [];
    try {
      const raw = typeof snapshot === 'string' ? JSON.parse(snapshot) : snapshot;
      if (Array.isArray(raw?.subForms)) {
        return raw.subForms.map((sf) => ({
          templateId: sf?.templateId || '',
          templateName: sf?.templateName || '',
          formStructure: sf?.formStructure || null,
          formData: sf?.formData || {},
        }));
      }
      if (raw && (raw.templateId || raw.formData)) {
        return [
          {
            templateId: raw.templateId || '',
            templateName: raw.templateName || '',
            formStructure: raw.formStructure || null,
            formData: raw.formData || {},
          },
        ];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  function parseSubFormName(snapshot) {
    const list = parseSubFormSnapshotList(snapshot);
    if (!list.length) return '';
    return list.map((x) => x.templateName).filter(Boolean).join('、');
  }

  function openSubForm(step) {
    const list = parseSubFormSnapshotList(step.subFormSnapshot);
    if (!list.length) {
      ElMessage.warning(bt('bpm.k0424'));
      return;
    }
    subFormTitle.value = list.map((x) => x.templateName).filter(Boolean).join('、');
    subFormSnapshots.value = list;
    snapRefs.value = [];
    subFormVisible.value = true;
    nextTick(() => {
      list.forEach((snap, idx) => {
        snapRefs.value[idx]?.setData?.(snap.formStructure, snap.formData);
      });
    });
  }

  const approvalSteps = computed(() => {
    return props.steps.map((item) => {
      // 询价这边替换逻辑
      if (item.status && item.status === 'end') {
        return item;
      }
      let cc = '';
      if (item.type == '2' || item.type == '501') {
        (item.content?.nodeUserList || []).forEach((e) => {
          cc = cc + ' ' + (e?.name || '');
        });
        cc = '抄送给:' + cc;
      } else {
        cc = '';
      }
      return {
        time: item.local_timestamp || (typeof item.createTime === 'number' || /^\d{10,}$/.test(String(item.createTime || '')) ? formatTimestamp(Number(item.createTime)) : item.createTime),
        endTime: typeof item.endTime === 'number' || /^\d{10,}$/.test(String(item.endTime || '')) ? formatTimestamp(Number(item.endTime)) : item.endTime,
        title: item.taskName,
        subtitle: item.type == '-1' ? item.content?.nodeUserList?.map(e => e.name) || '' : item.createBy || '',
        desc: item.content?.opinion ? item.content.opinion : (item.taskName == '发起人' ? '提交申请' : ''),
        fileArgs: item.content?.fileArgs || [],
        subFormSnapshot: item.content?.subFormSnapshot || '',
        subFormName: parseSubFormName(item.content?.subFormSnapshot),
        deleteReason: item.typeName || '',
        typeTone: item.typeTone || 'primary',
        typeKey: item.typeKey || '',
        cc: cc,
        type: item.type,
      };
    });
  })

  const goProcessDetails = () => {
    if (props.busInstId) {
      router.push({ path: '/bpm/center', query: { instanceId: props.busInstId } });
    }
  };
  function convertMilliseconds(milliseconds) {
    const totalSeconds = Math.floor(milliseconds / 1000);
    const seconds = totalSeconds % 60;
    const minutes = Math.floor(totalSeconds / 60) % 60;
    const hours = Math.floor(totalSeconds / 3600) % 24;
    const days = Math.floor(totalSeconds / 86400);

    let result = '';

    if (days > 0) {
      result += `${days}天 `;
    }
    if (hours > 0) {
      result += `${hours}小时 `;
    }
    if (minutes > 0) {
      result += `${minutes}分钟 `;
    }
    if (seconds > 0 || result === '') {
      result += `${seconds}秒`;
    }
    return result.trim();
  }
  onMounted(() => {
    if(props.busInstId) {
      flInstance(props.busInstId).then((res) => {
        if (res.duration) {
          totalDuration.value = convertMilliseconds(res.duration);
        }
      });
    }
  });
</script>

<style scoped>
  .vertical-step-container {
    font-family: Arial, sans-serif;
    padding: 10px 0;
    position: relative;
  }

  .title {
    display: flex;
    height: 50px;
  }
  .title-time {
    width: 150px;
    text-align: left;
    height: 30px;
  }
  .title-content {
    margin-left: 40px;
    color: #4899d0;
    border: 1px solid #4899d0;
    height: 30px;
    padding: 5px;
  }
  .step-item {
    display: flex;
    position: relative;
    margin-bottom: 8px;
  }

  .time-column {
    width: 150px;
    text-align: left;
    padding-right: 16px;
  }

  .time {
    color: #666;
    font-size: 12px;
    line-height: 20px;
  }

  .step-indicator {
    display: flex;
    flex-direction: column;
    align-items: center;
    width: 24px;
  }

  .step-dot {
    width: 12px;
    height: 12px;
    border-radius: 50%;
    background-color: #4899d0;
    border: 2px solid #fff;
    box-sizing: border-box;
    z-index: 1;
  }

  .step-dot.tone-primary {
    background-color: #409eff;
  }

  .step-dot.tone-success {
    background-color: #67c23a;
  }

  .step-dot.tone-danger {
    background-color: #f56c6c;
  }

  .step-dot.tone-warning {
    background-color: #e6a23c;
  }

  .step-dot.tone-info {
    background-color: #0ea5e9;
  }

  /* .active-dot {
  background-color: v-bind('colors.finished');
  border-color: #e6f7ff;
} */

  /* .processing-dot {
  background-color: v-bind('colors.processing');
  border-color: #fffbe6;
} */

  /* .error-dot {
  background-color: v-bind('colors.error');
  border-color: #fff2f0;
} */

  .step-line {
    flex: 1;
    width: 1px;
    /* background-color: v-bind('colors.waiting'); */
    background-color: #4899d0;
    margin: 4px 0;
  }

  .active-line {
    /* background-color: v-bind('colors.finished'); */
  }

  .processing-line {
    /* background-color: v-bind('colors.processing'); */
  }

  .content-column {
    flex: 1;
    padding-left: 16px;
    padding-bottom: 20px;
  }

  .step-title {
    font-weight: bold;
    font-size: 14px;
    margin-bottom: 4px;
  }

  .step-subtitle {
    color: #666;
    font-size: 14px;
    margin-bottom: 2px;
  }

  .step-desc {
    color: #999;
    font-size: 14px;
  }

  .step-files {
    margin-top: 4px;
    font-size: 13px;
    color: #999;
  }

  .step-file-link {
    margin-right: 10px;
    color: #4899d0;
    text-decoration: underline;
    word-break: break-all;
  }

  .last-item .step-line {
    display: none;
  }
  .goProcessDetails {
    position: absolute;
    top: 10px;
    right: 50px;
  }
</style>
