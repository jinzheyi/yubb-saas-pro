<template>
  <el-drawer v-model="visible" :title="$t('bpm.k0748')" :size="isFullscreen ? '100%' : 900" append-to-body destroy-on-close>
    <template #header>
      <div class="flex items-center justify-between pr-4">
        <div class="flex items-center gap-1.5">
          <span class="text-base font-semibold text-slate-800">{{ $t('bpm.k0748') }}</span>
          <FieldHelpTip :content="$t('bpm.k0746')" />
        </div>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <div class="mb-3 rounded-lg border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-xs leading-5 text-slate-600">
      <b>{{ $t('bpm.k0096') }}</b>{{ $t('bpm.k0917') }}
    </div>

    <div class="mb-3 flex items-center justify-between gap-2">
      <el-radio-group v-model="typeFilter" size="small">
        <el-radio-button value="">{{ $t('bpm.k0180') }}</el-radio-button>
        <el-radio-button v-for="t in DS_TYPES" :key="t.value" :value="t.value">{{ t.label }}</el-radio-button>
      </el-radio-group>
      <div class="flex items-center gap-2">
        <el-input v-model="keyword" :placeholder="$t('bpm.k0705')" clearable style="width: 220px" @keyup.enter="load" @change="load" />
        <el-button type="primary" :icon="Plus" @click="openEdit()">{{ $t('bpm.k0761') }}</el-button>
      </div>
    </div>

    <el-table v-loading="loading" :data="filteredList" border size="small">
      <el-table-column prop="dsName" :label="$t('bpm.k0335')" min-width="160" show-overflow-tooltip />
      <el-table-column prop="dsCode" :label="$t('bpm.k1066')" min-width="170">
        <template #default="{ row }">
          <span class="font-mono text-xs text-slate-500">{{ row.dsCode }}</span>
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k1033')" width="130">
        <template #default="{ row }">
          <el-tag size="small" type="info">{{ typeLabel(row.dsType) }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="remark" :label="$t('bpm.k1185')" min-width="180" show-overflow-tooltip />
      <el-table-column :label="$t('bpm.k0963')" width="80">
        <template #default="{ row }">
          <el-tag size="small" :type="row.status === 0 ? 'success' : 'info'">{{ row.status === 0 ? $t('bpm.k0346') : $t('bpm.k0150') }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('bpm.k0723')" width="170" align="center">
        <template #default="{ row }">
          <el-button link type="primary" size="small" @click="openEdit(row)">{{ $t('bpm.k1067') }}</el-button>
          <el-popconfirm :title="$t('bpm.k0225')" width="320" @confirm="handleDelete(row)">
            <template #reference>
              <el-button link type="danger" size="small">{{ $t('bpm.k0223') }}</el-button>
            </template>
          </el-popconfirm>
        </template>
      </el-table-column>
    </el-table>

    <DataSourceEditDialog v-model="editVisible" :row="editingRow" @saved="load" />
  </el-drawer>
</template>

<script setup lang="ts">
  import { computed, ref, watch } from 'vue';
  import { Plus } from '@element-plus/icons-vue';
  import { ElMessage } from 'element-plus';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  import FieldHelpTip from './FieldHelpTip.vue';
  import WindowZoomToggle from './WindowZoomToggle.vue';
  import DataSourceEditDialog from './DataSourceEditDialog.vue';
import { bt } from '@/utils/bpmI18n'

  const DS_TYPES = [
    { value: 'DICT', label: bt('bpm.k1042') },
    { value: 'SQL_QUERY', label: bt('bpm.k0741') },
    { value: 'HTTP_API', label: bt('bpm.k0021') },
    { value: 'SPRING_BEAN', label: bt('bpm.k0339') },
  ];

  const props = defineProps({ modelValue: { type: Boolean, default: false } });
  const emit = defineEmits(['update:modelValue']);

  const visible = computed({
    get: () => props.modelValue,
    set: (v: boolean) => emit('update:modelValue', v),
  });
  const isFullscreen = ref(false);
  const loading = ref(false);
  const list = ref<any[]>([]);
  const keyword = ref('');
  const typeFilter = ref('');
  const editVisible = ref(false);
  const editingRow = ref<any>(null);

  const filteredList = computed(() => {
    const kw = keyword.value.trim().toLowerCase();
    return list.value.filter((d) => {
      if (typeFilter.value && d.dsType !== typeFilter.value) return false;
      if (!kw) return true;
      return String(d.dsName || '').toLowerCase().includes(kw) || String(d.dsCode || '').toLowerCase().includes(kw);
    });
  });

  const typeLabel = (t: string) => DS_TYPES.find((x) => x.value === t)?.label || t;

  const load = async () => {
    loading.value = true;
    try {
      const res: any = await bpmDataSourceApi.page({ page: 1, pageSize: 500, keyword: '' });
      list.value = res?.records || res?.list || [];
    } finally {
      loading.value = false;
    }
  };

  const openEdit = (row?: any) => {
    editingRow.value = row || null;
    editVisible.value = true;
  };

  const handleDelete = async (row: any) => {
    await bpmDataSourceApi.delete(row.id);
    ElMessage.success(bt('bpm.k0509'));
    await load();
  };

  const open = () => {
    visible.value = true;
    load();
  };

  watch(
    () => props.modelValue,
    (v) => {
      if (v) load();
    }
  );

  defineExpose({ open });
</script>
