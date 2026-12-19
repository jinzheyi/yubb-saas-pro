<template>
  <el-drawer v-model="visible" title="数据源管理" :size="isFullscreen ? '100%' : 900" append-to-body destroy-on-close>
    <template #header>
      <div class="flex items-center justify-between pr-4">
        <div class="flex items-center gap-1.5">
          <span class="text-base font-semibold text-slate-800">数据源管理</span>
          <FieldHelpTip content="数据源是表单联动、流程触发器、处理器共用的取数口。在这里统一登记，配置流程时直接选择即可。" />
        </div>
        <WindowZoomToggle v-model="isFullscreen" />
      </div>
    </template>

    <div class="mb-3 rounded-lg border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-xs leading-5 text-slate-600">
      <b>什么时候需要新建数据源：</b>流程里要“查某个业务表 / 调第三方接口 / 读字典”的时候。
      例如：请假流程自动查假期余额、报销流程调 ERP 预算接口。配置后可在触发器、处理器、表单数据联动中直接选择。
    </div>

    <div class="mb-3 flex items-center justify-between gap-2">
      <el-radio-group v-model="typeFilter" size="small">
        <el-radio-button label="">全部</el-radio-button>
        <el-radio-button v-for="t in DS_TYPES" :key="t.value" :label="t.value">{{ t.label }}</el-radio-button>
      </el-radio-group>
      <div class="flex items-center gap-2">
        <el-input v-model="keyword" placeholder="搜索名称或编码" clearable style="width: 220px" @keyup.enter="load" @change="load" />
        <el-button type="primary" :icon="Plus" @click="openEdit()">新增数据源</el-button>
      </div>
    </div>

    <el-table v-loading="loading" :data="filteredList" border size="small">
      <el-table-column prop="dsName" label="名称" min-width="160" show-overflow-tooltip />
      <el-table-column prop="dsCode" label="编码" min-width="170">
        <template #default="{ row }">
          <span class="font-mono text-xs text-slate-500">{{ row.dsCode }}</span>
        </template>
      </el-table-column>
      <el-table-column label="类型" width="130">
        <template #default="{ row }">
          <el-tag size="small" type="info">{{ typeLabel(row.dsType) }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="remark" label="说明" min-width="180" show-overflow-tooltip />
      <el-table-column label="状态" width="80">
        <template #default="{ row }">
          <el-tag size="small" :type="row.status === 0 ? 'success' : 'info'">{{ row.status === 0 ? '启用' : '停用' }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="170" align="center">
        <template #default="{ row }">
          <el-button link type="primary" size="small" @click="openEdit(row)">编辑</el-button>
          <el-popconfirm title="删除后引用该数据源的表单联动与节点动作将执行失败，确定删除？" width="320" @confirm="handleDelete(row)">
            <template #reference>
              <el-button link type="danger" size="small">删除</el-button>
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

  const DS_TYPES = [
    { value: 'DICT', label: '系统字典' },
    { value: 'SQL_QUERY', label: '数据库查询' },
    { value: 'HTTP_API', label: 'HTTP 接口' },
    { value: 'SPRING_BEAN', label: '后端服务' },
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
      const res: any = await bpmDataSourceApi.page({ pageNo: 1, pageSize: 500, keyword: '' });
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
    ElMessage.success('已删除');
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
