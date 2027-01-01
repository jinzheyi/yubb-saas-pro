<script>
  export default {
    name: 'ErRelateProcessMobile',
    inheritAttrs: false,
    customOptions: {},
  };
</script>
<script setup>
  import { ref, computed } from 'vue';
  import { processTaskPageMyApplicationApi, processTaskPageApprovedApi } from '@/api/bpm/processTask';

  const props = defineProps(['data', 'params']);
  const visible = ref(false);
  const loading = ref(false);
  const keyword = ref('');
  const list = ref([]);

  const selectedItems = computed({
    get() {
      const val = props.data?.options?.defaultValue;
      return Array.isArray(val) ? val : [];
    },
    set(val) {
      if (props.data?.options) {
        props.data.options.defaultValue = val;
      }
    },
  });

  const isDisabled = computed(() => Boolean(props.params?.disabled || props.data?.options?.disabled));

  const fetchInstances = async () => {
    loading.value = true;
    try {
      const scope = props.data?.options?.relateScope || 'myApplication';
      const api = scope === 'approved' ? processTaskPageApprovedApi : processTaskPageMyApplicationApi;
      const res = await api({
        page: 1,
        pageSize: 20,
        data: {
          processName: keyword.value || undefined,
        },
      });
      const records = res?.list || res?.records || [];
      list.value = props.data?.options?.onlyPassed
        ? records.filter((r) => r.instanceState === 1)
        : records;
    } finally {
      loading.value = false;
    }
  };

  const openPicker = () => {
    if (isDisabled.value) return;
    visible.value = true;
    fetchInstances();
  };

  const isSelected = (instanceId) => selectedItems.value.some((i) => String(i.instanceId) === String(instanceId));

  const toggleRow = (row) => {
    if (isSelected(row.instanceId)) {
      selectedItems.value = selectedItems.value.filter((i) => String(i.instanceId) !== String(row.instanceId));
      return;
    }
    const item = {
      instanceId: row.instanceId,
      instanceNo: row.instanceNo,
      processName: row.processName || row.processModeName,
      processId: row.processId,
      instanceState: row.instanceState,
    };
    if (props.data?.options?.multiple !== false) {
      selectedItems.value = [...selectedItems.value, item];
    } else {
      selectedItems.value = [item];
      visible.value = false;
    }
  };

  const removeItem = (instanceId) => {
    selectedItems.value = selectedItems.value.filter((i) => String(i.instanceId) !== String(instanceId));
  };
</script>
<template>
  <div class="w-full">
    <div class="flex flex-wrap items-center gap-1.5">
      <van-tag
        v-for="item in selectedItems"
        :key="item.instanceId"
        type="primary"
        plain
        :closeable="!isDisabled"
        @close="removeItem(item.instanceId)"
      >
        {{ item.processName }}
      </van-tag>
      <van-button v-if="!isDisabled" size="mini" type="primary" plain @click="openPicker">
        + 选择关联流程
      </van-button>
      <span v-else-if="!selectedItems.length" class="text-xs text-slate-400">{{ $t('bpm.k1201') }}</span>
    </div>
    <van-popup v-model:show="visible" position="bottom" round :style="{ height: '70%' }" teleport="body">
      <div class="flex flex-col h-full p-3">
        <div class="flex items-center justify-between pb-2 border-b border-slate-100">
          <span class="font-medium text-sm">选择关联流程</span>
          <van-button size="mini" plain @click="visible = false">完成</van-button>
        </div>
        <van-search v-model="keyword" placeholder="搜索流程名称" @search="fetchInstances" />
        <div class="flex-1 overflow-y-auto">
          <div v-if="loading" class="py-6 text-center text-xs text-slate-400">加载中...</div>
          <div v-else-if="!list.length" class="py-6 text-center text-xs text-slate-400">暂无数据</div>
          <van-cell
            v-for="row in list"
            :key="row.instanceId"
            :title="row.processName || row.processModeName"
            :label="row.instanceNo"
            clickable
            @click="toggleRow(row)"
          >
            <template #right-icon>
              <van-icon v-if="isSelected(row.instanceId)" name="success" color="#1989fa" />
            </template>
          </van-cell>
        </div>
      </div>
    </van-popup>
  </div>
</template>
