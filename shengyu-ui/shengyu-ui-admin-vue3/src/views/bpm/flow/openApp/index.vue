<template>
  <div class="p-4">
    <el-card shadow="never">
      <div class="mb-3 flex flex-wrap items-center gap-2">
        <el-input v-model="query.name" :placeholder="$t('ui.appName')" clearable style="width: 220px" @keyup.enter="handleSearch" />
        <el-button type="primary" @click="handleSearch">{{ $t('ui.query') }}</el-button>
        <el-button type="success" @click="openCreate">{{ $t('bpm.k0759') }}</el-button>
      </div>
      <el-card shadow="never" class="mb-3" style="background: var(--el-fill-color-light)">
        <div class="flex items-start gap-3">
          <el-icon :size="22" class="mt-0.5" style="color: var(--el-color-primary)"><Link /></el-icon>
          <div class="leading-6">
            <div class="font-bold mb-1">{{ $t('bpm.k0025') }}</div>
            <div class="text-sm" style="color: var(--el-text-color-secondary)">
              {{ $t('bpm.k0196') }}
            </div>
            <div class="text-sm mt-1" style="color: var(--el-text-color-secondary)">
              <b>{{ $t('bpm.k0129') }}</b>
              {{ $t('bpm.k0034') }} <span class="font-mono">/open-api/bpm/process/start</span> {{ $t('bpm.k1031') }}
            </div>
          </div>
        </div>
        <el-collapse class="mt-2">
          <el-collapse-item :title="$t('bpm.k0549')">
            <div class="text-sm leading-6" style="color: var(--el-text-color-secondary)">
              <div>{{ $t('bpm.k1217') }} <span class="font-mono">X-Bpm-AppKey / X-Bpm-Timestamp / X-Bpm-Nonce / X-Bpm-Signature</span>。</div>
              <div>{{ $t('bpm.k1032') }}</div>
              <div class="mt-1">{{ $t('bpm.k0686') }} <span class="font-mono">/open-api/bpm</span>{{ $t('bpm.k1478') }} <span class="font-mono">POST process/start</span>{{ $t('bpm.k0046') }} <span class="font-mono">GET process/get?instanceId=</span>{{ $t('bpm.k0044') }} <span class="font-mono">POST task/approve</span>{{ $t('bpm.k0045') }} <span class="font-mono">POST task/reject</span>。
              </div>
            </div>
          </el-collapse-item>
        </el-collapse>
      </el-card>
      <el-table v-loading="loading" :data="list" border stripe>
        <el-table-column prop="name" :label="$t('ui.appName')" min-width="140" show-overflow-tooltip />
        <el-table-column prop="appKey" label="AppKey" min-width="220" show-overflow-tooltip />
        <el-table-column prop="appSecret" label="AppSecret" min-width="180">
          <template #default="{ row }">
            <span class="font-mono text-xs">{{ row.appSecret }}</span>
          </template>
        </el-table-column>
        <el-table-column :label="$t('ui.authScope')" min-width="220" show-overflow-tooltip>
          <template #default="{ row }">
            {{ scopeLabels(row.scopes) }}
          </template>
        </el-table-column>
        <el-table-column :label="$t('ui.status')" width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 0 ? 'success' : 'info'" size="small">{{ row.status === 0 ? $t('bpm.k0346') : $t('bpm.k1022') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column :label="$t('ui.actions')" width="230" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">{{ $t('ui.edit') }}</el-button>
            <el-button link type="warning" @click="handleReset(row)">{{ $t('bpm.k1434') }}</el-button>
            <el-popconfirm :title="$t('bpm.k1001')" @confirm="handleDelete(row)">
              <template #reference>
                <el-button link type="danger">{{ $t('ui.delete') }}</el-button>
              </template>
            </el-popconfirm>
          </template>
        </el-table-column>
      </el-table>
      <div class="mt-3 flex justify-end">
        <el-pagination
          v-model:current-page="query.pageNo"
          v-model:page-size="query.pageSize"
          :total="total"
          :page-sizes="[10, 20, 50]"
          layout="total, sizes, prev, pager, next"
          @change="loadData"
        />
      </div>
    </el-card>

    <el-dialog v-model="editVisible" :title="editForm.id ? $t('bpm.k1071') : $t('bpm.k0759')" width="560px" append-to-body>
      <el-form :model="editForm" label-width="110px">
        <el-form-item :label="$t('ui.appName')" required>
          <el-input v-model="editForm.name" maxlength="100" />
        </el-form-item>
        <el-form-item :label="$t('ui.authScope')">
          <div class="w-full">
            <el-checkbox-group v-model="scopeList">
              <el-checkbox v-for="s in SCOPE_OPTIONS" :key="s.value" :label="s.value">{{ s.label }}</el-checkbox>
            </el-checkbox-group>
            <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
              {{ $t('bpm.k0308') }}
            </div>
          </div>
        </el-form-item>
        <el-form-item :label="$t('bpm.k0022')">
          <el-input v-model="editForm.allowedIps" :placeholder="$t('bpm.k1410')" />
        </el-form-item>
        <el-form-item :label="$t('ui.options')">
          <el-checkbox v-model="editForm.enabled">{{ $t('bpm.k0346') }}</el-checkbox>
        </el-form-item>
        <el-form-item :label="$t('ui.remark')">
          <el-input v-model="editForm.remark" type="textarea" :rows="2" maxlength="500" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="editVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">{{ $t('ui.save') }}</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="secretVisible" :title="$t('bpm.k0483')" width="520px" append-to-body>
      <el-alert type="success" :closable="false" class="mb-3" show-icon>
        <template #title>
          {{ $t('bpm.k0055') }}
        </template>
      </el-alert>
      <el-descriptions :column="1" border>
        <el-descriptions-item label="AppKey">{{ secretInfo.appKey }}</el-descriptions-item>
        <el-descriptions-item label="AppSecret">
          <span class="font-mono">{{ secretInfo.appSecret }}</span>
          <el-button link type="primary" size="small" class="ml-2" @click="copySecret">{{ $t('ui.copy') }}</el-button>
        </el-descriptions-item>
      </el-descriptions>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
  defineOptions({ name: 'BpmOpenApp' })
import { bt } from '@/utils/bpmI18n'
  import { reactive, ref, onMounted } from 'vue'
  import { ElMessage, ElMessageBox } from 'element-plus'
  import { Link } from '@element-plus/icons-vue'
  import {
    pageOpenAppApi,
    saveOpenAppApi,
    updateOpenAppApi,
    resetOpenAppSecretApi,
    deleteOpenAppApi
  } from '@/api/bpm/openApp'

  const loading = ref(false)
  const saving = ref(false)
  const list = ref<any[]>([])
  const total = ref(0)
  const query = reactive({ name: '', pageNo: 1, pageSize: 10 })
  const editVisible = ref(false)
  const secretVisible = ref(false)
  const secretInfo = reactive({ appKey: '', appSecret: '' })
  /** 授权范围：固定可选项，避免手工输入英文编码 */
  const SCOPE_OPTIONS = [
    { value: 'process:start', label: bt('bpm.k0284') },
    { value: 'process:query', label: bt('bpm.k0851') },
    { value: 'task:approve', label: bt('bpm.k0480') },
    { value: 'task:reject', label: bt('bpm.k0481') }
  ]
  const scopeList = ref<string[]>([])
  const scopeLabels = (scopes?: string) => {
    if (!scopes || scopes === '*') return bt('bpm.k0072')
    const set = new Set(String(scopes).split(',').map((v) => v.trim()))
    return SCOPE_OPTIONS.filter((s) => set.has(s.value)).map((s) => s.label).join('、') || scopes
  }

  const editForm = reactive<any>({
    id: undefined,
    name: '',
    scopes: '*',
    allowedIps: '',
    enabled: true,
    remark: ''
  })

  const handleSearch = () => {
    query.pageNo = 1
    loadData()
  }

  const loadData = async () => {
    loading.value = true
    try {
      const res = await pageOpenAppApi({
        name: query.name || undefined,
        pageNo: query.pageNo,
        pageSize: query.pageSize
      })
      list.value = res?.records || []
      total.value = Number(res?.total || 0)
    } finally {
      loading.value = false
    }
  }

  const openCreate = () => {
    Object.assign(editForm, { id: undefined, name: '', scopes: '*', allowedIps: '', enabled: true, remark: '' })
    scopeList.value = SCOPE_OPTIONS.map((s) => s.value)
    editVisible.value = true
  }

  const openEdit = (row: any) => {
    Object.assign(editForm, {
      id: row.id,
      name: row.name,
      scopes: row.scopes || '*',
      allowedIps: row.allowedIps || '',
      enabled: row.status === 0,
      remark: row.remark || ''
    })
    scopeList.value = !row.scopes || row.scopes === '*'
      ? SCOPE_OPTIONS.map((s) => s.value)
      : String(row.scopes).split(',').map((v) => v.trim()).filter(Boolean)
    editVisible.value = true
  }

  const handleSave = async () => {
    if (!editForm.name) {
      ElMessage.warning(bt('bpm.k1203'))
      return
    }
    if (!scopeList.value.length) {
      ElMessage.warning(bt('bpm.k1223'))
      return
    }
    saving.value = true
    try {
      const payload = {
        name: editForm.name,
        scopes: scopeList.value.join(','),
        allowedIps: editForm.allowedIps,
        status: editForm.enabled ? 0 : 1,
        remark: editForm.remark
      }
      if (editForm.id) {
        await updateOpenAppApi({ id: editForm.id, ...payload })
        ElMessage.success(bt('bpm.k0525'))
      } else {
        const res = await saveOpenAppApi(payload as any)
        secretInfo.appKey = res?.appKey || ''
        secretInfo.appSecret = res?.appSecret || ''
        secretVisible.value = true
      }
      editVisible.value = false
      await loadData()
    } finally {
      saving.value = false
    }
  }

  const handleReset = async (row: any) => {
    try {
      await ElMessageBox.confirm(`确定重置「${row.name}」的密钥？旧密钥将立即失效，第三方需更换配置。`, bt('bpm.k1434'), {
        type: 'warning'
      })
    } catch (e) {
      return
    }
    const res = await resetOpenAppSecretApi(row.id)
    secretInfo.appKey = row.appKey
    secretInfo.appSecret = res?.appSecret || ''
    secretVisible.value = true
    await loadData()
  }

  const handleDelete = async (row: any) => {
    await deleteOpenAppApi(row.id)
    ElMessage.success(bt('bpm.k0509'))
    await loadData()
  }

  const copySecret = async () => {
    try {
      await navigator.clipboard.writeText(secretInfo.appSecret)
      ElMessage.success(bt('bpm.k0517'))
    } catch (e) {
      ElMessage.warning(bt('bpm.k0387'))
    }
  }

  onMounted(loadData)
</script>
