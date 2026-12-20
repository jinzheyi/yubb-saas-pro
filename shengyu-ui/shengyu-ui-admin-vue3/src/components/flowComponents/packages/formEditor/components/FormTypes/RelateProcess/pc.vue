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
        + 选择关联审批单
      </el-button>
      <span v-else-if="!selectedItems.length" class="text-xs text-slate-400">未关联审批单</span>
    </div>

    <el-dialog v-model="visible" title="选择关联审批单" width="720px" append-to-body>
      <div class="mb-3 flex gap-2">
        <el-input v-model="keyword" placeholder="按流程名称搜索" clearable @keyup.enter="fetchInstances" />
        <el-button type="primary" @click="fetchInstances">查询</el-button>
      </div>
      <el-table v-loading="loading" :data="list" border size="small" max-height="360">
        <el-table-column prop="instanceId" label="实例编号" width="120" />
        <el-table-column prop="processName" label="流程名称" min-width="180" />
        <el-table-column prop="createBy" label="发起人" width="110" />
        <el-table-column label="状态" width="90">
          <template #default="{ row }">
            <el-tag v-if="row.instanceState === 1" type="success" size="small">已通过</el-tag>
            <el-tag v-else-if="row.instanceState === 0" type="warning" size="small">审批中</el-tag>
            <el-tag v-else type="info" size="small">已结束</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="90" align="center">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="selectRow(row)">选择</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-dialog>
  </div>
</template>
