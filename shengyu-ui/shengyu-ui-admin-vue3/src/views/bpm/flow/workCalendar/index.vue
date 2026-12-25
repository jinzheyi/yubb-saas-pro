<template>
  <div class="p-4">
    <el-card shadow="never" class="mb-3" style="background: var(--el-fill-color-light)">
      <div class="flex items-start gap-3">
        <el-icon :size="22" class="mt-0.5" style="color: var(--el-color-primary)"><Calendar /></el-icon>
        <div class="leading-6">
          <div class="font-bold mb-1">{{ $t('bpm.k0503') }}</div>
          <div class="text-sm" style="color: var(--el-text-color-secondary)">
            {{ $t('bpm.k0197') }}
          </div>
          <div class="text-sm mt-1" style="color: var(--el-text-color-secondary)">
            <b>{{ $t('bpm.k0129') }}</b>
            {{ $t('bpm.k0037') }}
          </div>
        </div>
      </div>
    </el-card>

    <el-card shadow="never">
      <div class="mb-3 flex items-center justify-between gap-3">
        <div class="flex items-center gap-2">
          <span class="text-sm" style="color: var(--el-text-color-regular)">{{ $t('bpm.k0538') }}</span>
          <el-input-number v-model="year" :min="2000" :max="2100" :step="1" step-strictly size="small" @change="loadList" />
          <span class="text-xs" style="color: var(--el-text-color-placeholder)">{{ $t('bpm.k0832') }}</span>
        </div>
        <el-button size="small" :loading="loading" @click="loadList">{{ $t('ui.refresh') }}</el-button>
      </div>

      <div class="mb-3 rounded-lg border p-3" style="border-color: var(--el-border-color); background: var(--el-fill-color-blank)">
        <div class="mb-2 text-[13px] font-semibold" style="color: var(--el-text-color-primary)">{{ $t('bpm.k0757') }}</div>
        <div class="flex flex-wrap items-center gap-2">
          <el-date-picker
            v-model="form.calendarDate"
            type="date"
            size="small"
            value-format="YYYY-MM-DD"
            :placeholder="$t('ui.selectDate')"
            style="width: 150px"
          />
          <el-select v-model="form.dayType" size="small" style="width: 140px">
            <el-option :value="1" :label="$t('ui.publicHoliday')" />
            <el-option :value="2" :label="$t('ui.makeupWorkday')" />
            <el-option :value="0" :label="$t('ui.workday')" />
          </el-select>
          <el-input v-model="form.name" size="small" :placeholder="$t('bpm.k0336')" style="width: 180px" />
          <el-button type="primary" size="small" :loading="saving" @click="handleSave">{{ $t('ui.save') }}</el-button>
        </div>
      </div>

      <div class="mb-3 rounded-lg border p-3" style="border-color: var(--el-border-color); background: var(--el-fill-color-blank)">
        <div class="mb-2 flex items-center justify-between">
          <div class="text-[13px] font-semibold" style="color: var(--el-text-color-primary)">{{ $t('bpm.k0639') }}</div>
          <span class="text-xs" style="color: var(--el-text-color-placeholder)">{{ $t('bpm.k0876') }}</span>
        </div>
        <div class="flex flex-wrap items-center gap-2">
          <el-date-picker
            v-model="batchForm.dates"
            type="dates"
            size="small"
            value-format="YYYY-MM-DD"
            :placeholder="$t('bpm.k0313')"
            style="width: 320px"
          />
          <el-select v-model="batchForm.dayType" size="small" style="width: 140px">
            <el-option :value="1" :label="$t('ui.publicHoliday')" />
            <el-option :value="2" :label="$t('ui.makeupWorkday')" />
            <el-option :value="0" :label="$t('ui.workday')" />
          </el-select>
          <el-input v-model="batchForm.name" size="small" :placeholder="$t('bpm.k0336')" style="width: 160px" />
          <el-button type="primary" size="small" :loading="saving" @click="handleSaveBatch">{{ $t('ui.batchSave') }}</el-button>
        </div>
      </div>

      <el-table v-loading="loading" :data="list" border size="small" max-height="420" style="width: 100%">
        <el-table-column prop="calendarDate" :label="$t('ui.date')" width="130" />
        <el-table-column :label="$t('ui.type')" width="110">
          <template #default="{ row }">
            <el-tag v-if="row.dayType === 1" size="small" type="danger">{{ $t('ui.publicHoliday') }}</el-tag>
            <el-tag v-else-if="row.dayType === 2" size="small" type="warning">{{ $t('ui.makeupWorkday') }}</el-tag>
            <el-tag v-else size="small" type="info">{{ $t('ui.workday') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="name" :label="$t('ui.name')" min-width="160" show-overflow-tooltip />
        <el-table-column prop="remark" :label="$t('ui.remark')" min-width="140" show-overflow-tooltip />
        <el-table-column :label="$t('ui.actions')" width="80" fixed="right">
          <template #default="{ row }">
            <el-button link type="danger" size="small" @click="handleDelete(row)">{{ $t('ui.delete') }}</el-button>
          </template>
        </el-table-column>
        <template #empty>
          <el-empty :description="$t('bpm.k0583')" :image-size="64" />
        </template>
      </el-table>
    </el-card>
  </div>
</template>

<script lang="ts" setup>
  defineOptions({ name: 'BpmWorkCalendar' })

  import { ref, reactive, onMounted } from 'vue'
  import { ElMessage, ElMessageBox } from 'element-plus'
  import { Calendar } from '@element-plus/icons-vue'
  import { deleteWorkCalendarApi, listWorkCalendarApi, saveWorkCalendarApi, saveWorkCalendarBatchApi } from '@/api/bpm/workCalendar'
import { bt } from '@/utils/bpmI18n'

  const year = ref(new Date().getFullYear())
  const list = ref<any[]>([])
  const loading = ref(false)
  const saving = ref(false)
  const form = reactive<any>({
    calendarDate: '',
    dayType: 1,
    name: '',
    remark: ''
  })
  const batchForm = reactive<any>({
    dates: [],
    dayType: 1,
    name: '',
    remark: ''
  })

  const loadList = async () => {
    loading.value = true
    try {
      const res: any = await listWorkCalendarApi(year.value)
      list.value = Array.isArray(res) ? res : []
    } finally {
      loading.value = false
    }
  }

  const handleSave = async () => {
    if (!form.calendarDate) {
      ElMessage.warning(bt('bpm.k1276'))
      return
    }
    saving.value = true
    try {
      await saveWorkCalendarApi({ ...form })
      ElMessage.success(bt('bpm.k0136'))
      form.calendarDate = ''
      form.name = ''
      form.remark = ''
      await loadList()
    } finally {
      saving.value = false
    }
  }

  const handleSaveBatch = async () => {
    if (!batchForm.dates || batchForm.dates.length === 0) {
      ElMessage.warning(bt('bpm.k1285'))
      return
    }
    saving.value = true
    try {
      const count = await saveWorkCalendarBatchApi({
        dates: batchForm.dates,
        dayType: batchForm.dayType,
        name: batchForm.name,
        remark: batchForm.remark
      })
      ElMessage.success(`已保存 ${count ?? batchForm.dates.length} 条日历配置`)
      batchForm.dates = []
      batchForm.name = ''
      batchForm.remark = ''
      await loadList()
    } finally {
      saving.value = false
    }
  }

  const handleDelete = async (row: any) => {
    try {
      await ElMessageBox.confirm(`确认删除 ${row.calendarDate} 的日历配置？`, bt('bpm.k0700'), { type: 'warning' })
    } catch {
      return
    }
    await deleteWorkCalendarApi(row.id)
    ElMessage.success(bt('bpm.k0509'))
    await loadList()
  }

  onMounted(loadList)
</script>
