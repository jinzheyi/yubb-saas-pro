<script>
  export default {
    name: 'ErRelateProcess',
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

  const selectRow = (row) => {
    const item = {
      instanceId: row.instanceId || row.id,
      processName: row.processName || `流程 #${row.instanceId || row.id}`,
      createTime: row.createTime,
    };
    const multiple = props.data?.options?.multiple !== false;
    if (multiple) {
      const exists = selectedItems.value.some((x) => x.instanceId === item.instanceId);
      if (!exists) {
        selectedItems.value = [...selectedItems.value, item];
      }
    } else {
      selectedItems.value = [item];
      visible.value = false;
    }
  };

  const removeTag = (instanceId) => {
    selectedItems.value = selectedItems.value.filter((x) => x.instanceId !== instanceId);
  };
</script>
<template>
  <div class="w-full">
    <div class="flex flex-wrap items-center gap-1.5">
      <el-tag
        v-for="item in selectedItems"
        :key="item.instanceId"
        :closable="!isDisabled"
        type="primary"
        @close="removeTag(item.instanceId)"
      >
        {{ item.processName }} (#{{ item.instanceId }})
      </el-tag>
      <el-button v-if="!isDisabled" size="small" type="primary" plain @click="openPicker">
        {{ $t('bpm.k0009') }}
      </el-button>
      <span v-else-if="!selectedItems.length" class="text-xs text-slate-400">{{ $t('bpm.k0816') }}</span>
    </div>

    <el-dialog v-model="visible" :title="$t('bpm.k1373')" width="720px" append-to-body>
      <div class="mb-3 flex gap-2">
        <el-input v-model="keyword" :placeholder="$t('bpm.k0680')" clearable @keyup.enter="fetchInstances" />
        <el-button type="primary" @click="fetchInstances">{{ $t('bpm.k0850') }}</el-button>
      </div>
      <el-table v-loading="loading" :data="list" border size="small" max-height="360">
        <el-table-column prop="instanceId" :label="$t('bpm.k0442')" width="120" />
        <el-table-column prop="processName" :label="$t('bpm.k0887')" min-width="180" />
        <el-table-column prop="createBy" :label="$t('bpm.k0270')" width="110" />
        <el-table-column :label="$t('bpm.k0963')" width="90">
          <template #default="{ row }">
            <el-tag v-if="row.instanceState === 1" type="success" size="small">{{ $t('bpm.k0533') }}</el-tag>
            <el-tag v-else-if="row.instanceState === 0" type="warning" size="small">{{ $t('bpm.k0445') }}</el-tag>
            <el-tag v-else type="info" size="small">{{ $t('bpm.k0530') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column :label="$t('bpm.k0723')" width="90" align="center">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="selectRow(row)">{{ $t('bpm.k1370') }}</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-dialog>
  </div>
</template>
