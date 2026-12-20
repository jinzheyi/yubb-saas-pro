<template>
  <el-dialog
    :model-value="modelValue"
    title="工作日历配置"
    width="760px"
    append-to-body
    destroy-on-close
    @update:model-value="(val) => emit('update:modelValue', val)"
  >
    <div class="mb-3 flex items-center justify-between gap-3">
      <div class="flex items-center gap-2">
        <span class="text-sm text-slate-600">年份：</span>
        <el-input-number v-model="year" :min="2000" :max="2100" :step="1" step-strictly size="small" @change="loadList" />
        <span class="text-xs text-slate-400">未配置的日期按周一至周五为工作日、周六周日为休息日处理</span>
      </div>
      <el-button size="small" :loading="loading" @click="loadList">刷新</el-button>
    </div>

    <div class="mb-3 rounded-lg border border-slate-200 bg-slate-50/60 p-3">
      <div class="mb-2 text-[13px] font-semibold text-slate-700">新增 / 覆盖单日配置</div>
      <div class="flex flex-wrap items-center gap-2">
        <el-date-picker
          v-model="form.calendarDate"
          type="date"
          size="small"
          value-format="YYYY-MM-DD"
          placeholder="选择日期"
          style="width: 150px"
        />
        <el-select v-model="form.dayType" size="small" style="width: 140px">
          <el-option :value="1" label="法定节假日" />
          <el-option :value="2" label="调休补班" />
          <el-option :value="0" label="工作日" />
        </el-select>
        <el-input v-model="form.name" size="small" placeholder="名称，如国庆节" style="width: 180px" />
        <el-button type="primary" size="small" :loading="saving" @click="handleSave">保存</el-button>
      </div>
    </div>

    <div class="mb-3 rounded-lg border border-slate-200 bg-slate-50/60 p-3">
      <div class="mb-2 flex items-center justify-between">
        <div class="text-[13px] font-semibold text-slate-700">手动批量维护（多选日期，一次写入同一类型）</div>
        <span class="text-xs text-slate-400">每年国务院节假日通知发布后，可在此手动维护，无需文件导入</span>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <el-date-picker
          v-model="batchForm.dates"
          type="dates"
          size="small"
          value-format="YYYY-MM-DD"
          placeholder="可多选多个日期（如国庆 10-01 ~ 10-07）"
          style="width: 320px"
        />
        <el-select v-model="batchForm.dayType" size="small" style="width: 140px">
          <el-option :value="1" label="法定节假日" />
          <el-option :value="2" label="调休补班" />
          <el-option :value="0" label="工作日" />
        </el-select>
        <el-input v-model="batchForm.name" size="small" placeholder="名称，如国庆节" style="width: 160px" />
        <el-button type="primary" size="small" :loading="saving" @click="handleSaveBatch">批量保存</el-button>
      </div>
    </div>

    <el-table v-loading="loading" :data="list" border size="small" max-height="380" style="width: 100%">
      <el-table-column prop="calendarDate" label="日期" width="130" />
      <el-table-column label="类型" width="110">
        <template #default="{ row }">
          <el-tag v-if="row.dayType === 1" size="small" type="danger">法定节假日</el-tag>
          <el-tag v-else-if="row.dayType === 2" size="small" type="warning">调休补班</el-tag>
          <el-tag v-else size="small" type="info">工作日</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="name" label="名称" min-width="160" show-overflow-tooltip />
      <el-table-column prop="remark" label="备注" min-width="140" show-overflow-tooltip />
      <el-table-column label="操作" width="80" fixed="right">
        <template #default="{ row }">
          <el-button link type="danger" size="small" @click="handleDelete(row)">删除</el-button>
        </template>
      </el-table-column>
      <template #empty>
        <el-empty description="当前年份暂无特殊日期配置" :image-size="64" />
      </template>
    </el-table>
  </el-dialog>
</template>

<script lang="ts" setup>
  import { ref, reactive, watch } from 'vue';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import { deleteWorkCalendarApi, listWorkCalendarApi, saveWorkCalendarApi, saveWorkCalendarBatchApi } from '@/api/bpm/workCalendar';

  const props = defineProps<{ modelValue: boolean }>();
  const emit = defineEmits<{ 'update:modelValue': [val: boolean] }>();

  const year = ref(new Date().getFullYear());
  const list = ref<any[]>([]);
  const loading = ref(false);
  const saving = ref(false);
  const form = reactive<any>({
    calendarDate: '',
    dayType: 1,
    name: '',
    remark: '',
  });
  const batchForm = reactive<any>({
    dates: [],
    dayType: 1,
    name: '',
    remark: '',
  });

  const loadList = async () => {
    loading.value = true;
    try {
      const res: any = await listWorkCalendarApi(year.value);
      list.value = Array.isArray(res) ? res : [];
    } finally {
      loading.value = false;
    }
  };

  watch(
    () => props.modelValue,
    (visible) => {
      if (visible) {
        loadList();
      }
    },
  );

  const handleSave = async () => {
    if (!form.calendarDate) {
      ElMessage.warning('请选择日期');
      return;
    }
    saving.value = true;
    try {
      await saveWorkCalendarApi({ ...form });
      ElMessage.success('保存成功');
      form.calendarDate = '';
      form.name = '';
      form.remark = '';
      await loadList();
    } finally {
      saving.value = false;
    }
  };

  const handleSaveBatch = async () => {
    if (!batchForm.dates || batchForm.dates.length === 0) {
      ElMessage.warning('请选择至少一个日期');
      return;
    }
    saving.value = true;
    try {
      const count = await saveWorkCalendarBatchApi({
        dates: batchForm.dates,
        dayType: batchForm.dayType,
        name: batchForm.name,
        remark: batchForm.remark,
      });
      ElMessage.success(`已保存 ${count ?? batchForm.dates.length} 条日历配置`);
      batchForm.dates = [];
      batchForm.name = '';
      batchForm.remark = '';
      await loadList();
    } finally {
      saving.value = false;
    }
  };

  const handleDelete = async (row: any) => {
    try {
      await ElMessageBox.confirm(`确认删除 ${row.calendarDate} 的日历配置？`, '提示', { type: 'warning' });
    } catch {
      return;
    }
    await deleteWorkCalendarApi(row.id);
    ElMessage.success('已删除');
    await loadList();
  };
</script>
