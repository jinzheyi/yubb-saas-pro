<template>
  <ContentWrap>
    <el-alert
      type="info"
      :closable="false"
      show-icon
      class="mb-14px"
      :title="$t('v.k0475')"
    />
    <el-form :inline="true" :model="queryParams" class="-mb-15px">
      <el-form-item :label="$t('ui.dsName')" prop="name">
        <el-input v-model="queryParams.name" :placeholder="$t('v.k0630')" clearable class="!w-220px" />
      </el-form-item>
      <el-form-item :label="$t('ui.dbType')" prop="dbType">
        <el-select v-model="queryParams.dbType" :placeholder="$t('v.k0127')" clearable class="!w-180px">
          <el-option label="MySQL 8" value="MYSQL" />
          <el-option label="PostgreSQL" value="POSTGRESQL" />
          <el-option :label="$t('v.k0756')" value="DM8" />
        </el-select>
      </el-form-item>
      <el-form-item>
        <el-button type="primary" @click="loadList">
          <Icon icon="ep:search" class="mr-5px" />{{ $t('ui.query') }}
        </el-button>
        <el-button v-hasPermi="['platform:tenant-datasource:create']" type="success" plain @click="openForm()">
          <Icon icon="ep:plus" class="mr-5px" />{{ $t('ui.addDatasource') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <ContentWrap>
    <el-table v-loading="loading" :data="list" stripe>
      <el-table-column :label="$t('v.k0384')" prop="dsKey" min-width="150" />
      <el-table-column :label="$t('ui.name')" prop="name" min-width="160" />
      <el-table-column :label="$t('ui.dbType')" prop="dbType" width="120" align="center">
        <template #default="{ row }">
          <el-tag>{{ row.dbType }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0349')" prop="networkMode" width="120" align="center">
        <template #default="{ row }">
          <el-tag :type="row.networkMode === 'SSH_TUNNEL' ? 'warning' : row.networkMode === 'SSL' ? 'success' : 'info'">
            {{ networkModeLabel(row.networkMode) }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0557')" prop="boundTenantCount" width="110" align="center" />
      <el-table-column width="200" align="center">
        <template #header>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0470') }}
            <el-tooltip
              :content="$t('v.k0055')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <template #default="{ row }">
          <el-tag :type="row.activeInPool ? 'success' : 'info'" class="mr-1">
            {{ row.activeInPool ? '已加载' : '懒加载待命' }}
          </el-tag>
          <el-tag :type="row.circuitBreakerState === 'CLOSED' ? 'success' : 'danger'">
            {{ row.circuitBreakerState || 'CLOSED' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('ui.healthStatus')" prop="healthStatus" width="120" align="center">
        <template #default="{ row }">
          <el-tooltip :content="row.lastCheckMessage || '尚未执行探活检测'" placement="top">
            <el-tag :type="row.healthStatus === 'HEALTHY' ? 'success' : row.healthStatus === 'UNHEALTHY' ? 'danger' : 'warning'">
              {{ row.healthStatus || 'UNKNOWN' }}
            </el-tag>
          </el-tooltip>
        </template>
      </el-table-column>
      <el-table-column :label="$t('ui.enabledStatus')" prop="status" width="90" align="center">
        <template #default="{ row }">
          <el-tag :type="row.status === 0 ? 'success' : 'info'">
            {{ row.status === 0 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column :label="$t('ui.actions')" width="260" fixed="right" align="center">
        <template #default="{ row }">
          <el-button v-hasPermi="['platform:tenant-datasource:query']" link type="primary" @click="handleTestById(row.id!)">{{ $t('ui.probe') }}</el-button>
          <el-button v-hasPermi="['platform:tenant-datasource:update']" link type="primary" @click="openForm(row)">{{ $t('ui.edit') }}</el-button>
          <el-tooltip :content="$t('v.k0286')" placement="top">
            <el-button v-hasPermi="['platform:tenant-datasource:update']" link type="warning" @click="handleEvict(row.dsKey)">{{ $t('ui.evictPool') }}</el-button>
          </el-tooltip>
          <el-button v-hasPermi="['platform:tenant-datasource:delete']" link type="danger" @click="handleDelete(row.id!)">{{ $t('ui.delete') }}</el-button>
        </template>
      </el-table-column>
    </el-table>
  </ContentWrap>

  <el-dialog v-model="dialogVisible" :title="form.id ? '编辑租户数据源' : '新增租户数据源'" width="760px" destroy-on-close>
    <el-form :model="form" label-width="155px">
      <el-divider content-position="left">{{ $t('v.k0212') }}</el-divider>

      <el-form-item required>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0384') }}
            <el-tooltip :content="$t('v.k0121')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="form.dsKey" :disabled="!!form.id" :placeholder="$t('v.k0225')" />
      </el-form-item>

      <el-form-item :label="$t('ui.dsName')" required>
        <el-input v-model="form.name" :placeholder="$t('v.k0231')" />
      </el-form-item>

      <el-form-item required>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0381') }}
            <el-tooltip :content="$t('v.k0550')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <div class="flex gap-2 w-full">
          <el-select v-model="form.dbType" class="flex-1" @change="handleDbTypeChange">
            <el-option :label="$t('v.k0028')" value="MYSQL" />
            <el-option label="PostgreSQL" value="POSTGRESQL" />
            <el-option :label="$t('v.k0204')" value="DM8" />
          </el-select>
          <el-button plain @click="fillUrlTemplate">{{ $t('v.k0213') }}</el-button>
        </div>
      </el-form-item>

      <el-form-item required>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0024') }}
            <el-tooltip :content="$t('v.k0451')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="form.jdbcUrl" placeholder="jdbc:mysql://127.0.0.1:3306/db_name?useSSL=false&serverTimezone=Asia/Shanghai" />
      </el-form-item>

      <el-form-item :label="$t('v.k0493')" required>
        <div class="flex gap-2 w-full">
          <el-input v-model="form.username" :placeholder="$t('v.k0380')" />
          <el-input v-model="form.password" type="password" show-password :placeholder="$t('v.k0256')" />
        </div>
      </el-form-item>

      <el-divider content-position="left">{{ $t('v.k0565') }}</el-divider>

      <el-form-item>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0566') }}
            <el-tooltip :content="$t('v.k0056')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="form.networkMode">
          <el-radio value="DIRECT">{{ $t('v.k0513') }}</el-radio>
          <el-radio value="SSL">{{ $t('v.k0049') }}</el-radio>
          <el-radio value="SSH_TUNNEL">{{ $t('v.k0044') }}</el-radio>
        </el-radio-group>
      </el-form-item>

      <template v-if="form.networkMode === 'SSL'">
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              {{ $t('v.k0051') }}
              <el-tooltip :content="$t('v.k0184')" placement="top">
                <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
              </el-tooltip>
            </span>
          </template>
          <div class="flex gap-2 w-full">
            <el-input v-model="form.sslTrustStorePath" :placeholder="$t('v.k0003')" />
            <el-input v-model="form.sslTrustStorePassword" type="password" show-password :placeholder="$t('v.k0050')" />
          </div>
        </el-form-item>
      </template>

      <template v-if="form.networkMode === 'SSH_TUNNEL'">
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              {{ $t('v.k0042') }}
              <el-tooltip :content="$t('v.k0181')" placement="top">
                <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
              </el-tooltip>
            </span>
          </template>
          <div class="flex gap-2 w-full">
            <el-input v-model="form.sshHost" :placeholder="$t('v.k0751')" />
            <el-input-number v-model="form.sshPort" :min="1" :max="65535" class="!w-130px" />
            <el-input v-model="form.sshUsername" :placeholder="$t('v.k0039')" />
          </div>
        </el-form-item>
        <el-form-item :label="$t('v.k0037')">
          <div class="flex flex-col gap-2 w-full">
            <el-input v-model="form.sshPassword" type="password" show-password :placeholder="$t('v.k0038')" />
            <el-input v-model="form.sshPrivateKey" type="textarea" :rows="2" :placeholder="$t('v.k0185')" />
          </div>
        </el-form-item>
        <el-form-item>
          <template #label>
            <span class="inline-flex items-center gap-1">
              {{ $t('v.k0763') }}
              <el-tooltip :content="$t('v.k0752')" placement="top">
                <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
              </el-tooltip>
            </span>
          </template>
          <div class="flex gap-2 w-full">
            <el-input v-model="form.remoteDbHost" :placeholder="$t('v.k0224')" />
            <el-input-number v-model="form.remoteDbPort" :min="1" :max="65535" class="!w-140px" />
          </div>
        </el-form-item>
      </template>

      <el-divider content-position="left">{{ $t('v.k0766') }}</el-divider>

      <el-form-item>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0767') }}
            <el-tooltip :content="$t('v.k0486')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <div class="flex gap-3 items-center">
          <span class="text-xs text-gray-500">{{ $t('v.k0431') }}</span>
          <el-input-number v-model="form.maxPoolSize" :min="1" :max="100" />
          <span class="text-xs text-gray-500">{{ $t('v.k0433') }}</span>
          <el-input-number v-model="form.minIdle" :min="0" :max="50" />
        </div>
      </el-form-item>

      <el-form-item>
        <template #label>
          <span class="inline-flex items-center gap-1">
            {{ $t('v.k0750') }}
            <el-tooltip :content="$t('v.k0764')" placement="top">
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <div class="flex gap-3 items-center">
          <span class="text-xs text-gray-500">{{ $t('v.k0578') }}</span>
          <el-input-number v-model="form.connectionTimeoutMs" :min="500" :max="30000" :step="500" />
          <span class="text-xs text-gray-500">{{ $t('v.k0048') }}</span>
          <el-input-number v-model="form.socketTimeoutMs" :min="1000" :max="60000" :step="1000" />
        </div>
      </el-form-item>

      <el-form-item :label="$t('ui.remark')">
        <el-input v-model="form.remark" type="textarea" :rows="2" :placeholder="$t('v.k0599')" />
      </el-form-item>

      <el-alert
        v-if="lastTestResult"
        :type="lastTestResult.success ? 'success' : 'error'"
        :title="lastTestResult.success
          ? `探活成功（耗时 ${lastTestResult.latencyMs}ms）：${lastTestResult.databaseProductName || ''} ${lastTestResult.databaseProductVersion || ''}`
          : `探活失败（耗时 ${lastTestResult.latencyMs}ms）：${lastTestResult.message}`"
        show-icon
        :closable="false"
      />
    </el-form>
    <template #footer>
      <el-button :loading="testing" @click="handleTestForm">
        <Icon icon="ep:connection" class="mr-4px" />{{ $t('ui.testConnection') }}
      </el-button>
      <el-button @click="dialogVisible = false">{{ $t('ui.cancel') }}</el-button>
      <el-button type="primary" :loading="submitting" @click="handleSubmit">{{ $t('ui.saveConfig') }}</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createTenantDataSource,
  deleteTenantDataSource,
  evictTenantDataSourcePool,
  getTenantDataSourceList,
  testTenantDataSourceById,
  testTenantDataSourceConfig,
  type TenantDataSourceTestResult,
  type TenantDataSourceVO,
  updateTenantDataSource
} from '@/api/platform/datasource'

defineOptions({ name: 'PlatformTenantDataSource' })

const loading = ref(false)
const testing = ref(false)
const submitting = ref(false)
const list = ref<TenantDataSourceVO[]>([])
const queryParams = reactive({ name: '', dbType: '' })
const dialogVisible = ref(false)
const lastTestResult = ref<TenantDataSourceTestResult | null>(null)

const form = reactive<TenantDataSourceVO>({
  dsKey: '',
  name: '',
  dbType: 'MYSQL',
  jdbcUrl: '',
  username: '',
  password: '',
  networkMode: 'DIRECT',
  sshPort: 22,
  remoteDbPort: 3306,
  maxPoolSize: 10,
  minIdle: 1,
  connectionTimeoutMs: 3000,
  socketTimeoutMs: 15000,
  status: 0,
  remark: ''
})

const networkModeLabel = (mode?: string) => {
  if (mode === 'SSL') return 'SSL 加密'
  if (mode === 'SSH_TUNNEL') return 'SSH 隧道'
  return '直连 / VPC'
}

const handleDbTypeChange = (dbType: string) => {
  if (dbType === 'MYSQL') form.remoteDbPort = 3306
  else if (dbType === 'POSTGRESQL') form.remoteDbPort = 5432
  else if (dbType === 'DM8') form.remoteDbPort = 5236
}

const fillUrlTemplate = () => {
  if (form.dbType === 'MYSQL') {
    form.jdbcUrl = 'jdbc:mysql://127.0.0.1:3306/tenant_db?useSSL=false&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true'
  } else if (form.dbType === 'POSTGRESQL') {
    form.jdbcUrl = 'jdbc:postgresql://127.0.0.1:5432/tenant_db?currentSchema=public'
  } else if (form.dbType === 'DM8') {
    form.jdbcUrl = 'jdbc:dm://127.0.0.1:5236?schema=TENANT_DB'
  }
}

const loadList = async () => {
  loading.value = true
  try {
    list.value = await getTenantDataSourceList(queryParams)
  } finally {
    loading.value = false
  }
}

const openForm = (row?: TenantDataSourceVO) => {
  lastTestResult.value = null
  Object.assign(form, {
    id: undefined,
    dsKey: '',
    name: '',
    dbType: 'MYSQL',
    jdbcUrl: '',
    username: '',
    password: '',
    networkMode: 'DIRECT',
    sshHost: '',
    sshPort: 22,
    sshUsername: '',
    sshPassword: '',
    sshPrivateKey: '',
    remoteDbHost: '',
    remoteDbPort: 3306,
    sslTrustStorePath: '',
    sslTrustStorePassword: '',
    maxPoolSize: 10,
    minIdle: 1,
    connectionTimeoutMs: 3000,
    socketTimeoutMs: 15000,
    status: 0,
    remark: ''
  })
  if (row) {
    Object.assign(form, { ...row, password: '', sshPassword: '', sshPrivateKey: '', sslTrustStorePassword: '' })
  }
  dialogVisible.value = true
}

const handleTestById = async (id: number) => {
  const res = await testTenantDataSourceById(id)
  if (res.success) {
    ElMessage.success(`探活成功 (${res.latencyMs}ms) - ${res.databaseProductName} ${res.databaseProductVersion}`)
  } else {
    ElMessage.error(res.message)
  }
  await loadList()
}

const handleTestForm = async () => {
  testing.value = true
  try {
    lastTestResult.value = await testTenantDataSourceConfig(form)
  } finally {
    testing.value = false
  }
}

const handleSubmit = async () => {
  submitting.value = true
  try {
    if (form.id) {
      await updateTenantDataSource(form)
      ElMessage.success('更新成功，已广播全集群刷新连接池')
    } else {
      await createTenantDataSource(form)
      ElMessage.success('新增成功')
    }
    dialogVisible.value = false
    await loadList()
  } finally {
    submitting.value = false
  }
}

const handleEvict = async (dsKey: string) => {
  await evictTenantDataSourcePool(dsKey)
  ElMessage.success(`已广播驱逐连接池 ${dsKey}`)
  await loadList()
}

const handleDelete = async (id: number) => {
  await ElMessageBox.confirm('确认删除该数据源配置？若仍有租户绑定将被拦截。', '提示', { type: 'warning' })
  await deleteTenantDataSource(id)
  ElMessage.success('删除成功')
  await loadList()
}

onMounted(loadList)
</script>
