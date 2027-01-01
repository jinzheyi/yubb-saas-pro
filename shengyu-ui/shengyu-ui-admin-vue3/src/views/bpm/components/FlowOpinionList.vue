<template>
  <div class="flow-opinion-list">
    <div class="opinion-toolbar">
      <div class="opinion-tabs">
        <span
          class="opinion-tab"
          :class="{ 'is-active': subTab === 'all' }"
          @click="subTab = 'all'"
        >
          流转意见
        </span>
        <span
          class="opinion-tab"
          :class="{ 'is-active': subTab === 'mine' }"
          @click="subTab = 'mine'"
        >
          与我相关
        </span>
      </div>
      <el-button link size="small" type="info" @click="reverseOrder = !reverseOrder">
        {{ reverseOrder ? '倒序（最新在前）' : '正序（最早在前）' }}
      </el-button>
    </div>

    <div v-if="displayList.length" class="opinion-rows">
      <div v-for="(item, idx) in displayList" :key="item.id || idx" class="opinion-row">
        <!-- 左侧：头像 + 姓名 + 部门 -->
        <div class="opinion-left">
          <el-avatar
            v-if="resolveOperatorAvatar(item)"
            :size="36"
            :src="resolveOperatorAvatar(item)"
            class="opinion-avatar-img"
          />
          <div v-else class="avatar-circle" :style="{ backgroundColor: getAvatarColor(item.operatorName) }">
            {{ getShortName(item.operatorName) }}
          </div>
          <div class="operator-meta">
            <div class="operator-name">{{ item.operatorName || '-' }}</div>
            <div class="operator-dept">{{ item.deptName || '-' }}</div>
          </div>
        </div>

        <!-- 右侧：意见/签名图/附件 + 接收人 + 时间与动作 -->
        <div class="opinion-right">
          <div v-if="item.signatureUrl" class="opinion-signature">
            <img :src="item.signatureUrl" :alt="item.operatorName" class="signature-img" />
          </div>
          <div v-if="item.opinionText" class="opinion-text">{{ item.opinionText }}</div>

          <div v-if="item.fileArgs && item.fileArgs.length" class="opinion-files">
            <span class="files-label">相关附件：</span>
            <a
              v-for="(f, fi) in item.fileArgs"
              :key="fi"
              :href="f.url"
              target="_blank"
              rel="noopener noreferrer"
              class="file-link"
            >
              {{ f.fileName || `附件${fi + 1}` }}
            </a>
          </div>

          <div v-if="item.subFormSnapshot" class="opinion-subform">
            <el-link type="primary" :underline="false" @click="openSubForm(item)">
              查看节点补充表单
            </el-link>
          </div>

          <div v-if="item.receiversText" class="opinion-receivers">
            接收人：{{ item.receiversText }}
          </div>

          <div class="opinion-footer">
            <span class="opinion-time">{{ item.timeText }}</span>
            <span class="opinion-node-action">[{{ item.nodeName }} / {{ item.actionLabel }}]</span>
          </div>
        </div>
      </div>
    </div>
    <el-empty v-else description="暂无流转意见" :image-size="64" />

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
          <er-form-preview
            v-if="snap.formStructure"
            :ref="(el) => setSnapRef(sIdx, el)"
            :is-show-complete-button="false"
            :file-upload-u-r-i="uploadFileApi"
          />
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, ref, nextTick, onMounted } from 'vue';
import dayjs from 'dayjs';
import { useUserStoreWithOut } from '@/store/modules/user';
import { erFormPreview } from '@/components/flowComponents/packages/formEditor';
import { getUploadUrl, normalizeFileAssetUrl } from '@/utils/upload';
import { ensureUserAvatarsLoaded, lookupUserAvatar } from '@/components/flowComponents/Flow/userAvatarCache';

const props = defineProps<{
  steps: any[];
}>();

const userStore = useUserStoreWithOut();
const currentUserId = computed(() => String(userStore.getUser?.id || ''));

const subTab = ref<'all' | 'mine'>('all');
const reverseOrder = ref(true); // 泛微默认倒序（最新在前）
const uploadFileApi = ref(getUploadUrl());

const AVATAR_COLORS = ['#38bdf8', '#60a5fa', '#f472b6', '#34d399', '#a78bfa', '#fb923c'];

const getAvatarColor = (name: string) => {
  if (!name) return AVATAR_COLORS[0];
  let hash = 0;
  for (let i = 0; i < name.length; i++) hash = (hash * 31 + name.charCodeAt(i)) >>> 0;
  return AVATAR_COLORS[hash % AVATAR_COLORS.length];
};

const getShortName = (name: string) => {
  if (!name) return '系统';
  const clean = name.trim();
  return clean.length > 2 ? clean.slice(clean.length - 2) : clean;
};

const formatTime = (val: any) => {
  if (!val) return '';
  const num = Number(val);
  const d = !Number.isNaN(num) && String(val).trim().length >= 10 ? dayjs(num) : dayjs(val);
  return d.isValid() ? d.format('YYYY-MM-DD HH:mm:ss') : String(val);
};

const normalizedList = computed(() => {
  const raw = Array.isArray(props.steps) ? props.steps : [];
  // 排除虚拟末尾"结束"占位行（如有）
  return raw
    .filter((item) => item && item.status !== 'end')
    .map((item) => {
      const content = item.content || {};
      const receivers: any[] = Array.isArray(content.receivers) && content.receivers.length
        ? content.receivers
        : Array.isArray(content.nodeUserList)
        ? content.nodeUserList
        : [];
      const operatorName =
        Number(item.type) === 999
          ? receivers.map((r) => r?.name).filter(Boolean).join('、') || '待处理'
          : item.createBy || '系统';
      const receiversText =
        Number(item.type) === 999
          ? ''
          : receivers.map((r) => r?.name).filter(Boolean).join('、');
      const actionLabel =
        Number(item.type) === -1
          ? '提交'
          : Number(item.type) === 1 || Number(item.type) === 3
          ? '批准'
          : item.typeName || '处理';
      return {
        id: item.id,
        createId: item.createId != null ? String(item.createId) : '',
        operatorName,
        operatorAvatar: content.operatorAvatar || item.operatorAvatar || '',
        deptName: content.operatorDeptName || '',
        signatureUrl: normalizeFileAssetUrl(content.signatureUrl),
        opinionText: content.opinion || '',
        fileArgs: Array.isArray(content.fileArgs)
          ? content.fileArgs.map((f: any) => (f?.url ? { ...f, url: normalizeFileAssetUrl(f.url) } : f))
          : [],
        subFormSnapshot: content.subFormSnapshot || '',
        receivers,
        receiversText,
        nodeName: item.taskName || '审批节点',
        actionLabel,
        timeText: formatTime(item.createTime),
        raw: item,
      };
    });
});

const resolveOperatorAvatar = (item: any) => {
  return item?.operatorAvatar || lookupUserAvatar(item?.createId, item?.operatorName) || '';
};

onMounted(() => {
  ensureUserAvatarsLoaded();
});

const displayList = computed(() => {
  let list = normalizedList.value;
  if (subTab.value === 'mine' && currentUserId.value) {
    list = list.filter(
      (item) =>
        item.createId === currentUserId.value ||
        item.receivers.some((r) => String(r?.id) === currentUserId.value)
    );
  }
  return reverseOrder.value ? [...list].reverse() : list;
});

const subFormVisible = ref(false);
const subFormTitle = ref('');
const subFormSnapshots = ref<any[]>([]);
const snapRefs = ref<any[]>([]);
const setSnapRef = (idx: number, el: any) => {
  if (el) snapRefs.value[idx] = el;
};

const openSubForm = (item: any) => {
  try {
    const raw = typeof item.subFormSnapshot === 'string' ? JSON.parse(item.subFormSnapshot) : item.subFormSnapshot;
    const list = Array.isArray(raw?.subForms) ? raw.subForms : raw ? [raw] : [];
    subFormSnapshots.value = list;
    subFormTitle.value = list.map((x: any) => x.templateName).filter(Boolean).join('、');
    snapRefs.value = [];
    subFormVisible.value = true;
    nextTick(() => {
      list.forEach((snap: any, idx: number) => {
        snapRefs.value[idx]?.setData?.(snap.formStructure, snap.formData);
      });
    });
  } catch {
    subFormSnapshots.value = [];
  }
};
</script>

<style scoped lang="scss">
.flow-opinion-list {
  width: 100%;
  background: transparent;
  .opinion-toolbar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    border-bottom: 1px solid var(--el-border-color-lighter);
    margin-bottom: 12px;
    .opinion-tabs {
      display: flex;
      gap: 24px;
      .opinion-tab {
        padding: 8px 2px;
        font-size: 13px;
        color: var(--el-text-color-regular);
        cursor: pointer;
        border-bottom: 2px solid transparent;
        &.is-active {
          color: var(--el-color-primary);
          font-weight: 600;
          border-bottom-color: var(--el-color-primary);
        }
      }
    }
  }
  .opinion-rows {
    display: flex;
    flex-direction: column;
    .opinion-row {
      display: flex;
      gap: 20px;
      padding: 16px 8px;
      border-bottom: 1px dashed var(--el-border-color-lighter);
      .opinion-left {
        width: 160px;
        flex-shrink: 0;
        display: flex;
        align-items: flex-start;
        gap: 10px;
        .avatar-circle {
          width: 36px;
          height: 36px;
          border-radius: 50%;
          color: #fff;
          font-size: 12px;
          font-weight: 600;
          display: flex;
          align-items: center;
          justify-content: center;
          flex-shrink: 0;
        }
        .operator-meta {
          .operator-name {
            font-size: 13px;
            font-weight: 500;
            color: var(--el-text-color-primary);
          }
          .operator-dept {
            margin-top: 2px;
            font-size: 12px;
            color: var(--el-text-color-secondary);
          }
        }
      }
      .opinion-right {
        flex: 1;
        min-width: 0;
        .opinion-signature {
          margin-bottom: 6px;
          display: inline-block;
          background: #f8fafc;
          padding: 4px 8px;
          border-radius: 6px;
          .signature-img {
            max-height: 48px;
            object-fit: contain;
          }
        }
        .opinion-text {
          font-size: 13px;
          color: var(--el-text-color-primary);
          line-height: 1.6;
          margin-bottom: 6px;
          white-space: pre-wrap;
        }
        .opinion-files {
          font-size: 12px;
          color: var(--el-text-color-secondary);
          margin-bottom: 6px;
          .file-link {
            color: var(--el-color-primary);
            margin-right: 10px;
            text-decoration: none;
            &:hover {
              text-decoration: underline;
            }
          }
        }
        .opinion-receivers {
          font-size: 12px;
          color: var(--el-text-color-regular);
          margin-bottom: 4px;
        }
        .opinion-footer {
          font-size: 12px;
          color: var(--el-text-color-secondary);
          display: flex;
          align-items: center;
          gap: 10px;
        }
      }
    }
  }
}
</style>
