<template>
  <Dialog v-model="dialogVisible" :title="`假期额度管理 - ${currentUserName}`" width="680px">
    <div class="mb-3 flex items-center justify-between text-xs text-slate-500">
      <span>年度：{{ currentYear }} 年（与流程引擎「提交校验 / 发起冻结 / 终审扣减 / 驳回退还」实时联动）</span>
      <el-date-picker
        v-model="currentYear"
        type="year"
        value-format="YYYY"
        format="YYYY年"
        :clearable="false"
        size="small"
        style="width: 115px"
        :placeholder="$t('v.k0770')"
        @change="loadBalances"
      />
    </div>

    <el-table v-loading="loading" :data="rows" border stripe style="width: 100%">
      <el-table-column prop="label" :label="$t('v.k0111')" width="130">
        <template #default="{ row }">
          <span class="font-medium">{{ row.label }}</span>
          <span class="ml-1 text-xs text-slate-400">({{ row.leaveType }})</span>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0320')" width="160" align="center">
        <template #default="{ row }">
          <el-input-number
            v-model="row.totalDays"
            :min="0"
            :max="365"
            :step="0.5"
            :precision="2"
            size="small"
            controls-position="right"
            style="width: 120px"
          />
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0272')" width="110" align="center">
        <template #default="{ row }">
          <span>{{ Number(row.usedDays || 0).toFixed(2) }}</span>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0242')" width="110" align="center">
        <template #default="{ row }">
          <el-tag v-if="Number(row.frozenDays || 0) > 0" type="warning" size="small">
            {{ Number(row.frozenDays).toFixed(2) }}
          </el-tag>
          <span v-else class="text-slate-400">0.00</span>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0313')" align="center">
        <template #default="{ row }">
          <el-tag
            :type="calcAvailable(row) > 0 ? 'success' : 'info'"
            size="small"
          >
            {{ calcAvailable(row).toFixed(2) }}
          </el-tag>
        </template>
      </el-table-column>
    </el-table>

    <template #footer>
      <el-button @click="dialogVisible = false">{{ $t('ui.close') }}</el-button>
      <el-button type="primary" :loading="saving" @click="handleSave">{{ $t('v.k0108') }}</el-button>
    </template>
  </Dialog>
</template>

<script lang="ts" setup>
import request from '@/config/axios'

defineOptions({ name: 'UserLeaveBalanceModal' })

const LEAVE_TYPES = [
  { leaveType: 'annual', label: '年假' },
  { leaveType: 'compensatory', label: '调休' },
  { leaveType: 'personal', label: '事假' },
  { leaveType: 'sick', label: '病假' },
]

const message = useMessage()
const dialogVisible = ref(false)
const loading = ref(false)
const saving = ref(false)
const currentUserId = ref<number | string>('')
const currentUserName = ref('')
const currentYear = ref(String(new Date().getFullYear()))
const rows = ref<any[]>([])

const calcAvailable = (row: any) => {
  return Number(row.totalDays || 0) - Number(row.usedDays || 0) - Number(row.frozenDays || 0)
}

const loadBalances = async () => {
  if (!currentUserId.value) return
  loading.value = true
  try {
    const res: any = await request.get({
      url: '/system/leave-balance/user-list',
      params: { userId: currentUserId.value, year: Number(currentYear.value) },
    })
    const list = Array.isArray(res) ? res : []
    rows.value = LEAVE_TYPES.map((t) => {
      const matched = list.find((item: any) => item.leaveType === t.leaveType)
      return {
        leaveType: t.leaveType,
        label: t.label,
        totalDays: Number(matched?.totalDays ?? 0),
        usedDays: Number(matched?.usedDays ?? 0),
        frozenDays: Number(matched?.frozenDays ?? 0),
      }
    })
  } finally {
    loading.value = false
  }
}

const open = async (row: any) => {
  currentUserId.value = row.id
  currentUserName.value = row.nickname || row.username || String(row.id)
  dialogVisible.value = true
  await loadBalances()
}

const handleSave = async () => {
  saving.value = true
  try {
    await Promise.all(
      rows.value.map((r) =>
        request.post({
          url: '/system/leave-balance/save',
          data: {
            userId: currentUserId.value,
            leaveYear: Number(currentYear.value),
            leaveType: r.leaveType,
            totalDays: r.totalDays,
          },
        })
      )
    )
    message.success('假期额度保存成功')
    await loadBalances()
  } finally {
    saving.value = false
  }
}

defineExpose({ open })
</script>
