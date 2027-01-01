<script>
  export default {
    name: 'ErApprovalOpinion',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { inject, computed } from 'vue';
  import dayjs from 'dayjs';
  import { normalizeFileAssetUrl } from '@/utils/upload';

  const props = defineProps(['data', 'params']);
  const ER = inject('Everright', null);
  const approvalRecords = inject('bpmApprovalRecords', []);

  const opts = computed(() => props.data?.options || {});
  const isEditMode = computed(() => ER?.state?.mode === 'edit');

  const formatTime = (val) => {
    if (!val) return '';
    const num = Number(val);
    const d = !Number.isNaN(num) && String(val).trim().length >= 10 ? dayjs(num) : dayjs(val);
    return d.isValid() ? d.format(opts.value.dateFormat || 'YYYY-MM-DD') : String(val);
  };

  const matchedRecords = computed(() => {
    const rawList = Array.isArray(approvalRecords?.value)
      ? approvalRecords.value
      : Array.isArray(approvalRecords)
      ? approvalRecords
      : [];
    if (!rawList.length) return [];

    const bindMode = opts.value.bindMode || 'nodeName';
    const bindKeys = Array.isArray(opts.value.bindNodeKeys) ? opts.value.bindNodeKeys : [];
    const bindNames = Array.isArray(opts.value.bindNodeNames) ? opts.value.bindNodeNames : [];
    // 排除待办/系统抄送/未处理节点
    const excludedTypes = new Set([999, 2, 500, 501]);

    const filtered = rawList.filter((item) => {
      if (!item || excludedTypes.has(Number(item.type))) return false;
      if (!item.createBy && !item.content?.opinion && !item.content?.signatureUrl) return false;
      if (bindMode === 'nodeKey' && bindKeys.length) {
        return bindKeys.includes(item.taskKey);
      }
      if (bindNames.length) {
        return bindNames.some((n) => item.taskName === n || String(item.taskName || '').includes(n));
      }
      return false;
    });

    if (!filtered.length) return [];
    if ((opts.value.displayStrategy || 'latest') === 'latest') {
      return [filtered[filtered.length - 1]];
    }
    return filtered;
  });
</script>
<template>
  <div
    class="er-approval-opinion w-full py-1"
    :style="{ textAlign: opts.align || 'center' }"
  >
    <div
      v-if="isEditMode"
      class="rounded border border-dashed px-2 py-1 text-xs"
      style="border-color: var(--el-border-color); background: var(--el-fill-color-light); color: var(--el-text-color-secondary);"
    >
      [节点审批意见: {{ (opts.bindNodeNames && opts.bindNodeNames.length ? opts.bindNodeNames.join('、') : (opts.bindNodeKeys || []).join('、')) || '未绑定节点' }}]
    </div>
    <template v-else-if="matchedRecords.length">
      <div
        v-for="(rec, idx) in matchedRecords"
        :key="rec.id || idx"
        class="opinion-entry"
        :class="{ 'mt-2 border-t border-[var(--el-border-color-lighter)] pt-2': idx > 0 }"
      >
        <div
          v-if="opts.showOpinion !== false && rec.content?.opinion"
          class="whitespace-pre-wrap text-[13px] leading-5 text-[var(--el-text-color-primary)]"
        >
          {{ rec.content.opinion }}
        </div>
        <div
          v-if="opts.showAttachments !== false && rec.content?.fileArgs?.length"
          class="mt-1 text-[12px] text-[var(--el-text-color-secondary)]"
        >
          <span>相关附件:</span>
          <a
            v-for="(f, fi) in rec.content.fileArgs"
            :key="fi"
            :href="f.url"
            target="_blank"
            rel="noopener noreferrer"
            class="ml-1 text-[var(--el-color-primary)] hover:underline"
          >
            {{ f.fileName || `附件${fi + 1}` }}
          </a>
        </div>
        <div class="mt-1 flex flex-wrap items-center gap-2" :style="{ justifyContent: opts.align === 'left' ? 'flex-start' : opts.align === 'right' ? 'flex-end' : 'center' }">
          <img
            v-if="opts.showSignature !== false && rec.content?.signatureUrl"
            :src="normalizeFileAssetUrl(rec.content.signatureUrl)"
            :alt="rec.createBy || '签名'"
            :style="{ height: (opts.signatureHeight || 40) + 'px', objectFit: 'contain' }"
          />
          <span v-else class="text-[13px] text-[var(--el-text-color-primary)]">{{ rec.createBy }}</span>
          <span class="text-[13px] text-[var(--el-text-color-regular)]">{{ formatTime(rec.createTime) }}</span>
        </div>
      </div>
    </template>
    <div v-else class="min-h-[22px] text-[13px] text-[var(--el-text-color-placeholder)]">
      {{ opts.emptyText || '' }}
    </div>
  </div>
</template>
