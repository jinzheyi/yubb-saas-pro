<template>
  <el-drawer
    v-model="dialogVisible"
    :size="isDrawerFullscreen ? '100%' : '840px'"
    :show-close="false"
    destroy-on-close
  >
    <template #header="{ close, titleId, titleClass }">
      <div class="flex items-center justify-between w-full">
        <span :id="titleId" :class="titleClass" class="font-600 text-16px text-gray-800">
          {{ $t('v.dsManagerTitle', { name: tenantName }) }}
        </span>
        <div class="flex items-center gap-12px">
          <el-tooltip :content="isDrawerFullscreen ? $t('v.restoreWindow') : $t('v.fullscreenWindow')" placement="bottom">
            <Icon
              class="cursor-pointer text-gray-500 hover:text-blue-600 text-16px"
              :icon="isDrawerFullscreen ? 'radix-icons:exit-full-screen' : 'radix-icons:enter-full-screen'"
              @click="isDrawerFullscreen = !isDrawerFullscreen"
            />
          </el-tooltip>
          <el-tooltip :content="$t('v.k0135')" placement="bottom">
            <Icon
              class="cursor-pointer text-gray-500 hover:text-blue-600 text-18px"
              icon="ep:close"
              @click="close"
            />
          </el-tooltip>
        </div>
      </div>
    </template>
    <div v-loading="loading" class="space-y-16px">
      <!-- 1. 当前已生效配置概览（一目了然） -->
      <el-descriptions :title="$t('v.k0315')" :column="3" border size="small">
        <el-descriptions-item :label="$t('ui.tenantId')">{{ tenantId }}</el-descriptions-item>
        <el-descriptions-item :label="$t('v.k0801')">
          <el-tag size="small" :type="modeTagType(savedSnapshot.isolationMode)">
            {{ modeLabel(savedSnapshot.isolationMode) }}
          </el-tag>
          <el-tag v-if="savedSnapshot.readOnly" size="small" type="danger" class="ml-6px">{{ $t('ui.readOnlyMaint') }}</el-tag>
        </el-descriptions-item>
        <el-descriptions-item :label="$t('ui.primaryDs')">
          <span>{{ primaryDisplayName(savedSnapshot.primaryDsKey) }}</span>
        </el-descriptions-item>
        <el-descriptions-item :label="$t('ui.rwSplit')" :span="3">
          <template v-if="savedSnapshot.rwSplitEnabled && savedSnapshot.readonlyDsKeys">
            {{ $t('v.rwSplitSummary', { replicas: savedSnapshot.readonlyDsKeys, strategy: strategyLabel(savedSnapshot.loadBalanceStrategy), sticky: savedSnapshot.masterStickyMs }) }}
          </template>
          <template v-else>{{ $t('v.k0439') }}</template>
        </el-descriptions-item>
      </el-descriptions>

      <!-- 2. 隔离模式与路由配置 -->
      <el-form :model="form" label-position="top" class="pt-4px">
        <el-form-item required>
          <template #label>
            <span class="inline-flex items-center gap-1">
              {{ $t('v.k0801') }}
              <el-tooltip
                :content="$t('v.k0133')"
                placement="top"
              >
                <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
              </el-tooltip>
            </span>
          </template>
          <el-radio-group v-model="form.isolationMode" @change="handleModeChange">
            <el-radio-button value="SHARED_POOL">{{ $t('v.k0132') }}</el-radio-button>
            <el-radio-button value="CELL_POOL">{{ $t('v.k0142') }}</el-radio-button>
            <el-radio-button value="DEDICATED_DB">{{ $t('v.k0488') }}</el-radio-button>
            <el-radio-button value="REMOTE_DEDICATED">{{ $t('v.k0762') }}</el-radio-button>
          </el-radio-group>
        </el-form-item>

        <el-form-item v-if="isSharedPool" :label="$t('ui.primaryDs')">
          <div class="w-full space-y-10px">
            <span class="text-13px text-gray-500">{{ $t('v.k0285') }}</span>
            <!-- 防误降级护栏警示：当前租户已运行在独立/分组库，试图切回共享池时强提醒 -->
            <el-alert
              v-if="isDowngradingToShared"
              type="error"
              :closable="false"
              show-icon
              :title="$t('v.k0809')"
            >
              <div class="text-12px leading-20px space-y-8px mt-4px">
                <div>
                  {{ $t('v.k0316') }}<strong>{{ savedSnapshot.primaryDsKey }}</strong>{{ $t('v.k0814') }}<strong>{{ $t('v.k0489') }}</strong>。
                </div>
                <div class="flex flex-wrap items-center gap-10px">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:migrate']"
                    type="primary"
                    size="small"
                    :loading="migratingBack"
                    @click="handleMigrateBack"
                  >
                    {{ $t('v.k0239') }}
                  </el-button>
                  <el-checkbox v-model="form.forceDowngrade">
                    {{ $t('v.k0323') }}
                  </el-checkbox>
                </div>
              </div>
            </el-alert>
          </div>
        </el-form-item>

        <template v-else>
          <el-form-item required>
            <template #label>
              <span class="inline-flex items-center gap-1">
                {{ $t('v.k0078') }}
                <el-tooltip :content="$t('v.k0338')" placement="top">
                  <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
                </el-tooltip>
              </span>
            </template>
            <el-select
              v-model="form.primaryDsKey"
              filterable
              clearable
              class="w-full"
              :placeholder="$t('v.k0605')"
            >
              <el-option
                v-for="ds in customDataSourceList"
                :key="ds.dsKey"
                :label="`${ds.name} (${ds.dsKey} / ${ds.dbType})`"
                :value="ds.dsKey"
              />
            </el-select>
          </el-form-item>

          <el-form-item>
            <template #label>
              <span class="inline-flex items-center gap-1">
                {{ $t('v.k0744') }}
                <el-tooltip :content="$t('v.k0303')" placement="top">
                  <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
                </el-tooltip>
              </span>
            </template>
            <el-switch v-model="form.rwSplitEnabled" :active-text="$t('v.k0301')" :inactive-text="$t('v.k0135')" />
          </el-form-item>

          <template v-if="form.rwSplitEnabled">
            <el-form-item :label="$t('v.k0176')" required>
              <el-select
                v-model="selectedReplicaKeys"
                multiple
                filterable
                collapse-tags
                class="w-full"
                :placeholder="$t('v.k0705')"
              >
                <el-option
                  v-for="ds in replicaCandidates"
                  :key="ds.dsKey"
                  :label="`${ds.name} (${ds.dsKey} / ${ds.dbType})`"
                  :value="ds.dsKey"
                />
              </el-select>
            </el-form-item>

            <el-row :gutter="16">
              <el-col :span="14">
                <el-form-item :label="$t('v.k0746')">
                  <el-radio-group v-model="form.loadBalanceStrategy">
                    <el-radio value="ROUND_ROBIN">{{ $t('v.k0755') }}</el-radio>
                    <el-radio value="RANDOM">{{ $t('v.k0799') }}</el-radio>
                    <el-radio value="LEAST_LATENCY">{{ $t('v.k0426') }}</el-radio>
                  </el-radio-group>
                </el-form-item>
              </el-col>
              <el-col :span="10">
                <el-form-item>
                  <template #label>
                    <span class="inline-flex items-center gap-1">
                      {{ $t('v.k0545') }}
                      <el-tooltip :content="$t('v.k0139')" placement="top">
                        <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
                      </el-tooltip>
                    </span>
                  </template>
                  <el-input-number v-model="form.masterStickyMs" :min="0" :max="60000" :step="500" class="!w-full" />
                </el-form-item>
              </el-col>
            </el-row>
          </template>
        </template>
      </el-form>

      <!-- 3. 本租户专属数据源列表（仅在非共享池模式下展示，直接维护本租户的库） -->
      <div v-if="!isSharedPool">
        <div class="mb-8px flex items-center justify-between">
          <span class="text-14px font-600 text-gray-800">{{ $t('v.k0444') }}</span>
          <div class="flex items-center gap-8px">
            <el-button size="small" @click="refreshDataSources">{{ $t('ui.refresh') }}</el-button>
            <el-button
              v-hasPermi="['platform:tenant-datasource:create']"
              type="primary"
              size="small"
              @click="openDsDialog()"
            >
              {{ $t('ui.addDatasource') }}
            </el-button>
          </div>
        </div>

        <el-table
          :data="customDataSourceList"
          size="small"
          border
          :empty-text="$t('v.k0419')"
        >
          <el-table-column :label="$t('v.k0192')" min-width="175">
            <template #default="{ row }">
              <div class="flex items-center gap-6px">
                <span class="font-500">{{ row.name }}</span>
                <el-tag v-if="form.primaryDsKey === row.dsKey" type="primary" size="small">{{ $t('ui.primaryDb') }}</el-tag>
                <el-tag
                  v-else-if="form.rwSplitEnabled && selectedReplicaKeys.includes(row.dsKey)"
                  type="success"
                  size="small"
                >
                  {{ $t('ui.replicaDb') }}
                </el-tag>
              </div>
              <div class="text-12px text-gray-400">{{ row.dsKey }} · {{ row.dbType }}</div>
            </template>
          </el-table-column>
          <el-table-column :label="$t('ui.connAddress')" min-width="200" show-overflow-tooltip>
            <template #default="{ row }">
              <span class="text-12px text-gray-600">{{ formatJdbcShort(row.jdbcUrl) }}</span>
            </template>
          </el-table-column>
          <el-table-column :label="$t('ui.connPool')" width="96" align="center">
            <template #default="{ row }">
              <el-tag :type="row.activeInPool ? 'success' : 'info'" size="small">
                {{ row.activeInPool ? $t('v.poolRunning') : $t('v.poolUnloaded') }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column :label="$t('ui.healthStatus')" width="105" align="center">
            <template #default="{ row }">
              <el-tooltip :content="row.lastCheckMessage || $t('v.notProbedYet')" placement="top">
                <el-tag
                  :type="row.healthStatus === 'HEALTHY' ? 'success' : row.healthStatus === 'UNHEALTHY' ? 'danger' : 'info'"
                  size="small"
                >
                  {{ row.healthStatus === 'HEALTHY' ? $t('v.healthNormal') : row.healthStatus === 'UNHEALTHY' ? $t('v.healthAbnormal') : $t('v.healthUnchecked') }}
                </el-tag>
              </el-tooltip>
            </template>
          </el-table-column>
          <el-table-column :label="$t('ui.actions')" width="230" align="center" fixed="right">
            <template #default="{ row }">
              <div class="flex flex-wrap items-center justify-center gap-x-2px gap-y-2px">
                <el-tooltip :content="$t('v.k0241')" placement="top">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:query']"
                    link
                    type="primary"
                    size="small"
                    :loading="testingId === row.id"
                    @click="handleTestById(row)"
                  >
                    {{ $t('ui.probe') }}
                  </el-button>
                </el-tooltip>
                <el-tooltip :content="$t('v.k0194')" placement="top">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:init']"
                    link
                    type="success"
                    size="small"
                    :loading="initializingId === row.id"
                    @click="handleInitializeDs(row)"
                  >
                    {{ $t('ui.initialize') }}
                  </el-button>
                </el-tooltip>
                <el-tooltip :content="$t('v.k0110')" placement="top">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:update']"
                    link
                    type="primary"
                    size="small"
                    @click="openDsDialog(row)"
                  >
                    {{ $t('ui.edit') }}
                  </el-button>
                </el-tooltip>
                <el-tooltip :content="$t('v.k0287')" placement="top">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:update']"
                    link
                    type="warning"
                    size="small"
                    @click="handleEvictPool(row)"
                  >
                    {{ $t('ui.reload') }}
                  </el-button>
                </el-tooltip>
                <el-tooltip :content="$t('v.k0147')" placement="top">
                  <el-button
                    v-hasPermi="['platform:tenant-datasource:delete']"
                    link
                    type="danger"
                    size="small"
                    @click="handleDeleteDs(row)"
                  >
                    {{ $t('ui.delete') }}
                  </el-button>
                </el-tooltip>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <!-- 4. 高级运维（默认折叠） -->
      <el-collapse v-model="advancedPanels">
        <el-collapse-item name="advanced">
          <template #title>
            <span class="text-13px text-gray-600">{{ $t('v.k0811') }}</span>
          </template>
          <el-form :model="form" label-position="top" class="pt-6px">
            <el-form-item>
              <template #label>
                <span class="inline-flex items-center gap-1">
                  {{ $t('v.k0757') }}
                  <el-tooltip :content="$t('v.k0207')" placement="top">
                    <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
                  </el-tooltip>
                </span>
              </template>
              <el-switch
                v-model="form.readOnly"
                style="--el-switch-on-color: #f56c6c"
                :active-text="$t('v.k0177')"
                :inactive-text="$t('v.k0466')"
              />
            </el-form-item>

            <el-form-item v-if="canSkipTenantLine">
              <template #label>
                <span class="inline-flex items-center gap-1">
                  {{ $t('v.k0754') }}
                  <el-tooltip :content="$t('v.k0300')" placement="top">
                    <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
                  </el-tooltip>
                </span>
              </template>
              <el-switch v-model="form.skipTenantLine" :active-text="$t('v.k0753')" :inactive-text="$t('v.k0109')" />
            </el-form-item>

            <el-form-item :label="$t('v.k0175')" class="!mb-0">
              <el-input v-model="form.remark" :placeholder="$t('v.k0769')" />
            </el-form-item>

            <!-- 数据迁移与残留清理生命周期运维（仅当前已绑定独立/分组库时展示） -->
            <template v-if="isCurrentlyIsolated">
              <el-divider content-position="left">{{ $t('v.k0387') }}</el-divider>
              <el-form-item :label="$t('v.k0386')">
                <div class="flex flex-wrap items-center gap-10px">
                  <el-tooltip
                    :content="$t('v.k0123')"
                    placement="top"
                  >
                    <el-button
                      v-hasPermi="['platform:tenant-datasource:migrate']"
                      type="warning"
                      plain
                      size="small"
                      :loading="migratingBack"
                      @click="handleMigrateBack"
                    >
                      {{ $t('ui.migrateBackShared') }}
                    </el-button>
                  </el-tooltip>
                  <el-tooltip
                    :content="$t('v.k0317')"
                    placement="top"
                  >
                    <el-button
                      v-hasPermi="['platform:tenant-datasource:purge']"
                      type="danger"
                      plain
                      size="small"
                      :loading="purgingShared"
                      @click="handlePurgeSharedData"
                    >
                      {{ $t('ui.purgeSharedResidual') }}
                    </el-button>
                  </el-tooltip>
                </div>
              </el-form-item>
            </template>
          </el-form>
        </el-collapse-item>
      </el-collapse>
    </div>

    <template #footer>
      <div class="flex justify-end gap-10px">
        <el-button @click="dialogVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button
          v-hasPermi="['platform:tenant-datasource:update']"
          type="primary"
          :loading="submitting"
          :disabled="isDowngradingToShared && !form.forceDowngrade"
          @click="handleSubmit"
        >
          {{ $t('ui.saveConfig') }}
        </el-button>
      </div>
    </template>
  </el-drawer>

  <!-- 子弹窗：新增 / 编辑本租户数据源（复用平台标准 Dialog，自带放大/缩小与拖拽） -->
  <Dialog
    v-model="dsDialogVisible"
    :title="dsForm.id ? `编辑数据源 - ${tenantName}` : `新增数据源 - ${tenantName}`"
    width="660px"
    append-to-body
  >
    <el-form :model="dsForm" label-position="top">
      <el-form-item :label="$t('v.k0384')" required>
        <el-input v-model="dsForm.dsKey" :disabled="Boolean(dsForm.id)" :placeholder="$t('v.k0229')" />
      </el-form-item>
      <el-form-item :label="$t('ui.name')" required>
        <el-input v-model="dsForm.name" :placeholder="$t('v.k0232')" />
      </el-form-item>
      <el-form-item :label="$t('ui.dbType')" required>
        <el-radio-group v-model="dsForm.dbType">
          <el-radio-button value="MYSQL">MySQL 8</el-radio-button>
          <el-radio-button value="POSTGRESQL">PostgreSQL</el-radio-button>
          <el-radio-button value="DM8">{{ $t('v.k0756') }}</el-radio-button>
        </el-radio-group>
      </el-form-item>
      <el-form-item :label="$t('v.k0023')" required>
        <el-input v-model="dsForm.jdbcUrl" placeholder="jdbc:mysql://127.0.0.1:3306/db_name?useSSL=false&serverTimezone=Asia/Shanghai" />
      </el-form-item>
      <el-row :gutter="12">
        <el-col :span="12">
          <el-form-item :label="$t('ui.userName')" required>
            <el-input v-model="dsForm.username" :placeholder="$t('v.k0382')" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item :label="$t('ui.password')" :required="!dsForm.id">
            <el-input v-model="dsForm.password" type="password" show-password :placeholder="dsForm.id ? '留空不修改' : '数据库密码'" />
          </el-form-item>
        </el-col>
      </el-row>
      <el-form-item :label="$t('v.k0349')">
        <el-radio-group v-model="dsForm.networkMode">
          <el-radio value="DIRECT">{{ $t('v.k0512') }}</el-radio>
          <el-radio value="SSL">{{ $t('v.k0046') }}</el-radio>
          <el-radio value="SSH_TUNNEL">{{ $t('v.k0043') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <template v-if="dsForm.networkMode === 'SSH_TUNNEL'">
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item :label="$t('v.k0035')"><el-input v-model="dsForm.sshHost" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item :label="$t('v.k0040')"><el-input-number v-model="dsForm.sshPort" :min="1" :max="65535" class="!w-full" /></el-form-item>
          </el-col>
        </el-row>
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item :label="$t('v.k0041')"><el-input v-model="dsForm.sshUsername" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item :label="$t('v.k0036')"><el-input v-model="dsForm.sshPassword" type="password" show-password :placeholder="$t('v.k0504')" /></el-form-item>
          </el-col>
        </el-row>
        <el-form-item :label="$t('v.k0185')">
          <el-input v-model="dsForm.sshPrivateKey" type="textarea" :rows="2" :placeholder="$t('v.k0185')" />
        </el-form-item>
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item :label="$t('v.k0760')"><el-input v-model="dsForm.remoteDbHost" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item :label="$t('v.k0761')"><el-input-number v-model="dsForm.remoteDbPort" :min="1" :max="65535" class="!w-full" /></el-form-item>
          </el-col>
        </el-row>
      </template>
      <template v-if="dsForm.networkMode === 'SSL'">
        <el-form-item :label="$t('v.k0045')">
          <el-input v-model="dsForm.sslTrustStorePath" :placeholder="$t('v.k0186')" />
        </el-form-item>
        <el-form-item label="TrustStore 密码">
          <el-input v-model="dsForm.sslTrustStorePassword" type="password" show-password placeholder="留空表示不修改或无密码" />
        </el-form-item>
      </template>
      <el-row :gutter="12">
        <el-col :span="12">
          <el-form-item :label="$t('v.k0430')"><el-input-number v-model="dsForm.maxPoolSize" :min="2" :max="100" class="!w-full" /></el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item :label="$t('v.k0432')"><el-input-number v-model="dsForm.minIdle" :min="0" :max="50" class="!w-full" /></el-form-item>
        </el-col>
      </el-row>
      <el-row :gutter="12">
        <el-col :span="12">
          <el-form-item label="连接超时(ms)"><el-input-number v-model="dsForm.connectionTimeoutMs" :min="1000" :max="60000" :step="1000" class="!w-full" /></el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item label="Socket超时(ms)"><el-input-number v-model="dsForm.socketTimeoutMs" :min="1000" :max="120000" :step="1000" class="!w-full" /></el-form-item>
        </el-col>
      </el-row>
      <el-form-item :label="$t('ui.enabledStatus')">
        <el-radio-group v-model="dsForm.status">
          <el-radio :value="0">启用</el-radio>
          <el-radio :value="1">停用</el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item :label="$t('ui.remark')">
        <el-input v-model="dsForm.remark" :placeholder="$t('v.k0768')" />
      </el-form-item>
    </el-form>
    <template #footer>
      <div class="flex justify-between w-full">
        <el-tooltip :content="$t('v.k0092')" placement="top">
          <el-button :loading="dsTesting" @click="handleTestDsConfig">{{ $t('ui.testConnection') }}</el-button>
        </el-tooltip>
        <div>
          <el-button @click="dsDialogVisible = false">{{ $t('ui.cancel') }}</el-button>
          <el-button type="primary" :loading="dsSubmitting" @click="handleSaveDs">{{ $t('ui.save') }}</el-button>
        </div>
      </div>
    </template>
  </Dialog>
</template>

<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  bindTenantDataSource,
  createTenantDataSource,
  deleteTenantDataSource,
  evictTenantDataSourcePool,
  getTenantDataSourceBinding,
  getTenantDataSourceList,
  initializeTenantDataSource,
  migrateBackTenantDataSource,
  purgeTenantSharedData,
  testTenantDataSourceById,
  testTenantDataSourceConfig,
  updateTenantDataSource,
  type TenantDataSourceBindVO,
  type TenantDataSourceVO
} from '@/api/platform/datasource'

defineOptions({ name: 'TenantDataSourceBindForm' })

const { t } = useI18n()

const emit = defineEmits(['success'])

const dialogVisible = ref(false)
const isDrawerFullscreen = ref(false)
const loading = ref(false)
const submitting = ref(false)
const testingId = ref<string | number | null>(null)
const initializingId = ref<string | number | null>(null)
const migratingBack = ref(false)
const purgingShared = ref(false)
const tenantId = ref<string | number>('')
const tenantName = ref('')
const dataSourceList = ref<TenantDataSourceVO[]>([])
const selectedReplicaKeys = ref<string[]>([])
const advancedPanels = ref<string[]>([])

const savedSnapshot = reactive<TenantDataSourceBindVO>({
  tenantId: '',
  isolationMode: 'SHARED_POOL',
  primaryDsKey: 'master',
  readonlyDsKeys: '',
  rwSplitEnabled: false,
  loadBalanceStrategy: 'ROUND_ROBIN',
  masterStickyMs: 3000,
  skipTenantLine: false,
  readOnly: false,
  forceDowngrade: false,
  remark: ''
})

const form = reactive<TenantDataSourceBindVO>({
  tenantId: '',
  isolationMode: 'SHARED_POOL',
  primaryDsKey: 'master',
  readonlyDsKeys: '',
  rwSplitEnabled: false,
  loadBalanceStrategy: 'ROUND_ROBIN',
  masterStickyMs: 3000,
  skipTenantLine: false,
  readOnly: false,
  forceDowngrade: false,
  remark: ''
})

const dsDialogVisible = ref(false)
const dsSubmitting = ref(false)
const dsTesting = ref(false)
const dsForm = reactive<TenantDataSourceVO>({
  id: undefined,
  tenantId: '',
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
  minIdle: 2,
  connectionTimeoutMs: 5000,
  socketTimeoutMs: 15000,
  status: 0,
  remark: ''
})

const isSharedPool = computed(() => form.isolationMode === 'SHARED_POOL')
const isCurrentlyIsolated = computed(() => savedSnapshot.isolationMode !== 'SHARED_POOL')
const isDowngradingToShared = computed(() => isCurrentlyIsolated.value && isSharedPool.value)
const canSkipTenantLine = computed(
  () => form.isolationMode === 'DEDICATED_DB' || form.isolationMode === 'REMOTE_DEDICATED'
)
const customDataSourceList = computed(() =>
  dataSourceList.value.filter((ds) => ds.dsKey && ds.dsKey !== 'master')
)
const replicaCandidates = computed(() =>
  customDataSourceList.value.filter((ds) => ds.dsKey !== form.primaryDsKey)
)

const modeLabel = (mode?: string) => {
  if (mode === 'CELL_POOL') return t('v.k0142')
  if (mode === 'DEDICATED_DB') return t('v.k0488')
  if (mode === 'REMOTE_DEDICATED') return t('v.k0762')
  return t('v.k0132')
}
const modeTagType = (mode?: string) => {
  if (mode === 'REMOTE_DEDICATED') return 'danger'
  if (mode === 'DEDICATED_DB') return 'success'
  if (mode === 'CELL_POOL') return 'warning'
  return 'info'
}
const strategyLabel = (s?: string) => {
  if (s === 'RANDOM') return t('v.strategyRandom')
  if (s === 'LEAST_LATENCY') return t('v.strategyLeastLatency')
  return t('v.strategyRoundRobin')
}
const primaryDisplayName = (dsKey?: string) => {
  if (!dsKey || dsKey === 'master') return t('v.masterDefaultLabel')
  const found = dataSourceList.value.find((d) => d.dsKey === dsKey)
  return found ? `${found.name} (${found.dsKey})` : dsKey
}
const formatJdbcShort = (url?: string) => {
  if (!url) return '-'
  const noQuery = url.split('?')[0]
  return noQuery.replace(/^jdbc:[a-z0-9]+:\/\//i, '')
}

const handleModeChange = (mode: string) => {
  form.forceDowngrade = false
  if (mode === 'SHARED_POOL') {
    form.primaryDsKey = 'master'
    form.rwSplitEnabled = false
    form.skipTenantLine = false
    selectedReplicaKeys.value = []
  } else {
    if (form.primaryDsKey === 'master') {
      form.primaryDsKey = customDataSourceList.value[0]?.dsKey || ''
    }
    if (mode === 'CELL_POOL') {
      form.skipTenantLine = false
    }
  }
}

const refreshDataSources = async () => {
  const dsList = await getTenantDataSourceList({ tenantId: tenantId.value })
  dataSourceList.value = dsList || []
}

const open = async (row: { id: string | number; name: string }) => {
  tenantId.value = row.id
  tenantName.value = row.name
  dialogVisible.value = true
  loading.value = true
  try {
    const [dsList, binding] = await Promise.all([
      getTenantDataSourceList({ tenantId: row.id }),
      getTenantDataSourceBinding(row.id)
    ])
    dataSourceList.value = dsList || []
    const mode = (binding?.isolationMode || 'SHARED_POOL') as TenantDataSourceBindVO['isolationMode']
    const normalized: TenantDataSourceBindVO = {
      tenantId: row.id,
      isolationMode: mode,
      primaryDsKey:
        mode === 'SHARED_POOL'
          ? 'master'
          : binding?.primaryDsKey && binding.primaryDsKey !== 'master'
            ? binding.primaryDsKey
            : '',
      readonlyDsKeys: binding?.readonlyDsKeys || '',
      rwSplitEnabled: mode !== 'SHARED_POOL' && Boolean(binding?.rwSplitEnabled),
      loadBalanceStrategy: binding?.loadBalanceStrategy || 'ROUND_ROBIN',
      masterStickyMs: binding?.masterStickyMs ?? 3000,
      skipTenantLine: Boolean(binding?.skipTenantLine),
      readOnly: Boolean(binding?.readOnly),
      remark: binding?.remark || ''
    }
    Object.assign(savedSnapshot, normalized)
    Object.assign(form, { ...normalized, forceDowngrade: false })
    selectedReplicaKeys.value = form.readonlyDsKeys
      ? form.readonlyDsKeys.split(',').map((s) => s.trim()).filter(Boolean)
      : []
    advancedPanels.value = form.readOnly || form.skipTenantLine ? ['advanced'] : []
  } finally {
    loading.value = false
  }
}

const openDsDialog = (row?: TenantDataSourceVO) => {
  Object.assign(dsForm, {
    id: row?.id,
    tenantId: tenantId.value,
    dsKey: row?.dsKey || '',
    name: row?.name || '',
    dbType: row?.dbType || 'MYSQL',
    jdbcUrl: row?.jdbcUrl || '',
    username: row?.username || '',
    password: '',
    networkMode: row?.networkMode || 'DIRECT',
    sshHost: row?.sshHost || '',
    sshPort: row?.sshPort || 22,
    sshUsername: row?.sshUsername || '',
    sshPassword: '',
    sshPrivateKey: '',
    remoteDbHost: row?.remoteDbHost || '',
    remoteDbPort: row?.remoteDbPort || 3306,
    sslTrustStorePath: row?.sslTrustStorePath || '',
    sslTrustStorePassword: '',
    maxPoolSize: row?.maxPoolSize ?? 10,
    minIdle: row?.minIdle ?? 2,
    connectionTimeoutMs: row?.connectionTimeoutMs ?? 5000,
    socketTimeoutMs: row?.socketTimeoutMs ?? 15000,
    status: row?.status ?? 0,
    remark: row?.remark || ''
  })
  dsDialogVisible.value = true
}

const handleTestDsConfig = async () => {
  dsTesting.value = true
  try {
    const res = await testTenantDataSourceConfig({ ...dsForm, tenantId: tenantId.value })
    if (res.success) {
      ElMessage.success(`连接成功（${res.databaseProductName} ${res.databaseProductVersion}，${res.latencyMs}ms）`)
    } else {
      ElMessage.error(`连接失败：${res.message}`)
    }
  } finally {
    dsTesting.value = false
  }
}

const handleSaveDs = async () => {
  if (!dsForm.dsKey || !dsForm.name || !dsForm.jdbcUrl || !dsForm.username) {
    ElMessage.warning('请完善数据源 Key、名称、JDBC 地址与用户名')
    return
  }
  dsSubmitting.value = true
  try {
    const payload = { ...dsForm, tenantId: tenantId.value }
    if (dsForm.id) {
      await updateTenantDataSource(payload)
      ElMessage.success('数据源已更新')
    } else {
      await createTenantDataSource(payload)
      ElMessage.success('数据源已新增')
    }
    dsDialogVisible.value = false
    await refreshDataSources()
    if (!form.primaryDsKey && !isSharedPool.value) {
      form.primaryDsKey = payload.dsKey
    }
  } finally {
    dsSubmitting.value = false
  }
}

const handleTestById = async (row: TenantDataSourceVO) => {
  if (!row.id) return
  testingId.value = row.id
  try {
    const res = await testTenantDataSourceById(row.id)
    if (res.success) {
      ElMessage.success(`探活成功：${res.databaseProductName} ${res.databaseProductVersion}（${res.latencyMs}ms）`)
    } else {
      ElMessage.error(`探活失败：${res.message}`)
    }
    await refreshDataSources()
  } finally {
    testingId.value = null
  }
}

const handleInitializeDs = async (row: TenantDataSourceVO) => {
  if (!row.id) return
  try {
    await ElMessageBox.confirm(
      `将向「${row.name} (${row.dsKey})」初始化纯净的租户业务表结构（自动排除平台控制面与全局表），并同步当前租户（ID: ${tenantId.value}）的存量业务数据及核对行数。确认执行？`,
      '初始化租户独立库',
      { type: 'info', confirmButtonText: '初始化并同步数据', cancelButtonText: '取消' }
    )
  } catch {
    return
  }
  initializingId.value = row.id
  try {
    const res = await initializeTenantDataSource({
      dsId: row.id,
      tenantId: tenantId.value,
      syncTenantData: true
    })
    if (res.verified) {
      ElMessage.success(res.message)
    } else {
      ElMessage.warning(res.message)
    }
    await refreshDataSources()
  } finally {
    initializingId.value = null
  }
}

const handleEvictPool = async (row: TenantDataSourceVO) => {
  await evictTenantDataSourcePool(row.dsKey)
  ElMessage.success(`已触发连接池 ${row.dsKey} 热重载`)
  await refreshDataSources()
}

const handleDeleteDs = async (row: TenantDataSourceVO) => {
  if (!row.id) return
  await ElMessageBox.confirm(`确认删除数据源「${row.name} (${row.dsKey})」？`, '提示', { type: 'warning' })
  await deleteTenantDataSource(row.id)
  ElMessage.success('数据源已删除')
  if (form.primaryDsKey === row.dsKey) {
    form.primaryDsKey = ''
  }
  selectedReplicaKeys.value = selectedReplicaKeys.value.filter((k) => k !== row.dsKey)
  await refreshDataSources()
}

const handleMigrateBack = async () => {
  try {
    const { value } = await ElMessageBox.prompt(
      `此操作将把租户「${tenantName.value}」从独立库（${savedSnapshot.primaryDsKey}）安全反向回迁至平台共享主库：\n` +
        `1. 自动开启短时只读保护窗口（期间拦截写入）；\n` +
        `2. 覆盖清理共享库旧快照并回灌独立库 71 张最新业务表；\n` +
        `3. 逐表核对行数一致后自动切回共享池并恢复读写。\n\n` +
        `请输入租户名称「${tenantName.value}」确认执行：`,
      '安全反向回迁至共享库',
      {
        type: 'warning',
        confirmButtonText: '确认执行回迁',
        cancelButtonText: '取消',
        inputPlaceholder: tenantName.value
      }
    )
    if ((value || '').trim() !== tenantName.value) {
      ElMessage.warning('输入的租户名称不匹配，已取消操作')
      return
    }
  } catch {
    return
  }
  migratingBack.value = true
  try {
    const res = await migrateBackTenantDataSource(tenantId.value)
    ElMessage.success(res.message)
    dialogVisible.value = false
    emit('success')
  } finally {
    migratingBack.value = false
  }
}

const handlePurgeSharedData = async () => {
  try {
    const { value } = await ElMessageBox.prompt(
      `此操作将永久清理平台共享主库（master）中归属租户「${tenantName.value}」的 71 张历史业务表残留数据以释放空间（不影响平台控制面表，也不影响当前运行的独立库 ${savedSnapshot.primaryDsKey}）。\n\n` +
        `请确认该租户已在独立库稳定运行且无需无迁移直接回滚，输入租户名称「${tenantName.value}」确认清理：`,
      '清理共享库历史残留',
      {
        type: 'error',
        confirmButtonText: '确认永久清理',
        cancelButtonText: '取消',
        inputPlaceholder: tenantName.value
      }
    )
    if ((value || '').trim() !== tenantName.value) {
      ElMessage.warning('输入的租户名称不匹配，已取消操作')
      return
    }
  } catch {
    return
  }
  purgingShared.value = true
  try {
    const res = await purgeTenantSharedData(tenantId.value)
    ElMessage.success(res.message)
  } finally {
    purgingShared.value = false
  }
}

const handleSubmit = async () => {
  if (isDowngradingToShared.value && !form.forceDowngrade) {
    ElMessage.warning('防误降级拦截：请优先使用「安全反向回迁至共享库」，或勾选强制切回确认后再保存')
    return
  }
  if (!isSharedPool.value && (!form.primaryDsKey || form.primaryDsKey === 'master')) {
    ElMessage.warning('请先选择本租户主数据源')
    return
  }
  if (!isSharedPool.value && form.rwSplitEnabled && selectedReplicaKeys.value.length === 0) {
    ElMessage.warning('开启读写分离时请至少选择一个只读从库')
    return
  }
  if (isSharedPool.value) {
    form.primaryDsKey = 'master'
    form.rwSplitEnabled = false
    form.readonlyDsKeys = ''
    form.skipTenantLine = false
  } else {
    form.readonlyDsKeys = form.rwSplitEnabled ? selectedReplicaKeys.value.join(',') : ''
  }
  submitting.value = true
  try {
    await bindTenantDataSource(form)
    Object.assign(savedSnapshot, { ...form })
    ElMessage.success('数据源配置已保存并广播生效')
    dialogVisible.value = false
    emit('success')
  } finally {
    submitting.value = false
  }
}

defineExpose({ open })
</script>
