<template>

  <!-- 搜索 -->
  <ContentWrap>
    <el-form
      class="-mb-15px"
      :model="queryParams"
      ref="queryFormRef"
      :inline="true"
      label-width="auto"
    >
      <el-form-item :label="$t('ui.tenantName')" prop="name">
        <el-input
          v-model="queryParams.name"
          :placeholder="$t('ui.enterTenantName')"
          clearable
          @keyup.enter="handleQuery"
          class="!w-240px"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.contactName')" prop="contactName">
        <el-input
          v-model="queryParams.contactName"
          :placeholder="$t('ui.enterContactName')"
          clearable
          @keyup.enter="handleQuery"
          class="!w-240px"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.contactMobile')" prop="contactMobile">
        <el-input
          v-model="queryParams.contactMobile"
          :placeholder="$t('ui.enterContactMobile')"
          clearable
          @keyup.enter="handleQuery"
          class="!w-240px"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.tenantStatus')" prop="status">
        <el-select
          v-model="queryParams.status"
          :placeholder="$t('ui.selectTenantStatus')"
          clearable
          class="!w-240px"
        >
          <el-option
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.value"
            :label="dict.label"
            :value="dict.value"
          />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('ui.createTime')" prop="createTime">
        <el-date-picker
          v-model="queryParams.createTime"
          value-format="YYYY-MM-DD HH:mm:ss"
          type="daterange"
          :start-placeholder="$t('ui.startDate')"
          :end-placeholder="$t('ui.endDate')"
          :default-time="[new Date('1 00:00:00'), new Date('1 23:59:59')]"
          class="!w-240px"
        />
      </el-form-item>

      <el-form-item>
        <el-button @click="handleQuery">
          <Icon icon="ep:search" class="mr-5px" />
          {{ $t('ui.search') }}
        </el-button>
        <el-button @click="resetQuery">
          <Icon icon="ep:refresh" class="mr-5px" />
          {{ $t('ui.reset') }}
        </el-button>
        <el-button
          type="primary"
          plain
          @click="openForm('create')"
          v-hasPermi="['system:tenant:create']"
        >
          <Icon icon="ep:plus" class="mr-5px" />
          {{ $t('ui.add') }}
        </el-button>
        <el-button
          type="success"
          plain
          @click="handleExport"
          :loading="exportLoading"
          v-hasPermi="['system:tenant:export']"
        >
          <Icon icon="ep:download" class="mr-5px" />
          {{ $t('ui.export') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <!-- 列表 -->
  <ContentWrap>
    <el-table v-loading="loading" :data="list">
      <el-table-column :label="$t('ui.tenantId')" align="center" prop="id" />
      <el-table-column :label="$t('ui.tenantName')" align="center" prop="name" />
      <el-table-column :label="$t('ui.tenantPackage')" align="center" prop="packageId">
        <template #default="scope">
          <el-tag v-if="scope.row.packageId === 0" type="danger">{{ $t('ui.systemTenant') }}</el-tag>
          <template v-else v-for="item in packageList">
            <el-tag type="success" :key="item.id" v-if="item.id === scope.row.packageId">
              {{ item.name }}
            </el-tag>
          </template>
        </template>
      </el-table-column>
      <el-table-column :label="$t('ui.loginAccount')" align="center" prop="contactUserName" />
      <el-table-column :label="$t('ui.contactName')" align="center" prop="contactName" />
      <el-table-column :label="$t('ui.contactMobile')" align="center" prop="contactMobile" />
      <el-table-column :label="$t('ui.accountQuota')" align="center" prop="accountCount">
        <template #default="scope">
          <el-tag>{{ scope.row.accountCount }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column
        :label="$t('ui.expireTime')"
        align="center"
        prop="expireTime"
        width="180"
        :formatter="dateFormatter"
      />
      <el-table-column :label="$t('ui.domain')" align="center" prop="website" width="180" />
      <el-table-column :label="$t('ui.tenantStatus')" align="center" prop="status">
        <template #default="scope">
          <dict-tag :type="DICT_TYPE.COMMON_STATUS" :value="scope.row.status" />
        </template>
      </el-table-column>
      <el-table-column align="center" min-width="190">
        <template #header>
          <span class="inline-flex items-center gap-1">
            {{ $t('ui.dataIsolationRoute') }}
            <el-tooltip
              :content="$t('ui.dataIsolationTip')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-gray-400 cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <template #default="scope">
          <div class="flex flex-col items-center gap-1">
            <div class="flex items-center gap-1">
              <el-tag :type="isolationTagType(getBinding(scope.row.id)?.isolationMode)" size="small">
                {{ isolationModeLabel(getBinding(scope.row.id)?.isolationMode) }}
              </el-tag>
              <el-tag v-if="getBinding(scope.row.id)?.readOnly" type="danger" size="small">
                {{ $t('ui.readOnlyMigrating') }}
              </el-tag>
            </div>
            <span class="text-xs text-gray-500">
              {{ $t('ui.primaryShort') }}: {{ getBinding(scope.row.id)?.primaryDsKey || 'master' }}
              <template v-if="getBinding(scope.row.id)?.rwSplitEnabled && getBinding(scope.row.id)?.readonlyDsKeys">
                · {{ $t('ui.rwSplit') }}({{ getBinding(scope.row.id)?.readonlyDsKeys?.split(',').length }})
              </template>
            </span>
          </div>
        </template>
      </el-table-column>
      <el-table-column
        :label="$t('ui.createTime')"
        align="center"
        prop="createTime"
        width="180"
        :formatter="dateFormatter"
      />
      <el-table-column :label="$t('ui.actions')" align="center" width="240" fixed="right">
        <template #default="scope">
          <div class="flex flex-wrap items-center justify-center gap-x-4px gap-y-2px">
            <el-button
              link
              type="primary"
              @click="openForm('update', scope.row.id)"
              v-hasPermi="['system:tenant:update']"
            >
              {{ $t('ui.edit') }}
            </el-button>
            <el-button
              link
              type="primary"
              @click="openDataSourceBind(scope.row)"
              v-hasPermi="['system:tenant:update']"
            >
              {{ $t('ui.datasourceMgmt') }}
            </el-button>
            <el-button
              link
              type="primary"
              @click="openTerminalConfig(scope.row)"
              v-hasPermi="['system:oauth2-client:query']"
            >
              {{ $t('ui.terminalConfig') }}
            </el-button>
            <el-button
              link
              type="primary"
              @click="openSocialConfig(scope.row)"
              v-hasPermi="['system:tenant:update']"
            >
              {{ $t('ui.socialConfig') }}
            </el-button>
            <el-button
              link
              type="success"
              @click="openLoginDesign(scope.row)"
              v-hasPermi="['system:tenant:update']"
            >
              {{ $t('ui.loginDesign') }}
            </el-button>
            <el-button
              class="tenant-reset-password-button"
              link
              type="warning"
              @click="handleResetAdminPassword(scope.row)"
              v-hasPermi="['system:tenant:update']"
            >
              <Icon icon="ep:key" class="mr-2px" />{{ $t('ui.resetPassword') }}
            </el-button>
            <el-button
              link
              type="danger"
              @click="handleDelete(scope.row.id)"
              v-hasPermi="['system:tenant:delete']"
            >
              {{ $t('ui.delete') }}
            </el-button>
          </div>
        </template>
      </el-table-column>
    </el-table>
    <!-- 分页 -->
    <Pagination
      :total="total"
      v-model:page="queryParams.pageNo"
      v-model:limit="queryParams.pageSize"
      @pagination="getList"
    />
  </ContentWrap>

  <!-- 表单弹窗：添加/修改 -->
  <TenantForm ref="formRef" @success="getList" />
  <!-- 弹窗：租户终端配置（OAuth2 客户端覆盖） -->
  <TenantTerminalConfigForm ref="terminalConfigRef" />
  <!-- 弹窗：租户登录页低代码装修与安全配置 -->
  <TenantLoginDesignForm ref="loginDesignRef" @success="getList" />
  <!-- 弹窗：租户数据源与主从集群隔离路由配置 -->
  <TenantDataSourceBindForm ref="dataSourceBindRef" @success="loadBindings" />
  <!-- 弹窗：租户独立三方登录（钉钉/企微）覆盖配置 -->
  <TenantSocialConfigForm ref="socialConfigRef" />
</template>
<script lang="ts" setup>
import { DICT_TYPE, getIntDictOptions } from '@/utils/dict'
import { dateFormatter } from '@/utils/formatTime'
import download from '@/utils/download'
import * as TenantApi from '@/api/system/tenant'
import * as TenantPackageApi from '@/api/system/tenantPackage'
import {
  getTenantDataSourceBindingList,
  type TenantDataSourceBindVO
} from '@/api/platform/datasource'
import TenantForm from './TenantForm.vue'
import TenantTerminalConfigForm from './TenantTerminalConfigForm.vue'
import TenantLoginDesignForm from './TenantLoginDesignForm.vue'
import TenantDataSourceBindForm from './TenantDataSourceBindForm.vue'
import TenantSocialConfigForm from './TenantSocialConfigForm.vue'

defineOptions({ name: 'SystemTenant' })

const message = useMessage() // 消息弹窗
const { t } = useI18n() // 国际化

const loading = ref(true) // 列表的加载中
const total = ref(0) // 列表的总页数
const list = ref([]) // 列表的数据
const queryParams = reactive({
  pageNo: 1,
  pageSize: 10,
  name: undefined,
  contactName: undefined,
  contactMobile: undefined,
  status: undefined,
  createTime: []
})
const queryFormRef = ref() // 搜索的表单
const exportLoading = ref(false) // 导出的加载中
const packageList = ref([]) //租户套餐列表

/** 查询列表 */
const getList = async () => {
  loading.value = true
  try {
    const data = await TenantApi.getTenantPage(queryParams)
    list.value = data.list
    total.value = data.total
  } finally {
    loading.value = false
  }
}

/** 搜索按钮操作 */
const handleQuery = () => {
  queryParams.pageNo = 1
  getList()
}

/** 重置按钮操作 */
const resetQuery = () => {
  queryFormRef.value.resetFields()
  handleQuery()
}

/** 添加/修改操作 */
const formRef = ref()
const openForm = (type: string, id?: number) => {
  formRef.value.open(type, id)
}

/** 删除按钮操作 */
const handleDelete = async (id: number) => {
  try {
    // 删除的二次确认
    await message.delConfirm()
    // 发起删除
    await TenantApi.deleteTenant(id)
    message.success(t('common.delSuccess'))
    // 刷新列表
    await getList()
  } catch {}
}

/** 重置租户超管密码 */
const handleResetAdminPassword = async (row: TenantApi.TenantVO) => {
  try {
    const result = await message.prompt(
      `请输入租户“${row.name}”超管账号“${row.contactUserName || row.username}”的新密码`,
      '重置超管密码'
    )
    const password = result.value
    await TenantApi.resetTenantAdminPassword(row.id, password)
    message.success('密码已重置，最新密码已发送至租户超管邮箱')
  } catch {}
}

/** 租户终端配置（OAuth2 客户端覆盖） */
const terminalConfigRef = ref()
const openTerminalConfig = (row: TenantApi.TenantVO) => {
  terminalConfigRef.value.open(row.id, row.name)
}

/** 租户独立三方登录配置（钉钉/企微覆盖） */
const socialConfigRef = ref()
const openSocialConfig = (row: TenantApi.TenantVO) => {
  socialConfigRef.value.open(row.id, row.name)
}

/** 导出按钮操作 */
const handleExport = async () => {
  try {
    // 导出的二次确认
    await message.exportConfirm()
    // 发起导出
    exportLoading.value = true
    const data = await TenantApi.exportTenant(queryParams)
    download.excel(data, '租户列表.xls')
  } catch {
  } finally {
    exportLoading.value = false
  }
}

/** 初始化 **/
onMounted(async () => {
  await Promise.all([getList(), loadBindings()])
  packageList.value = await TenantPackageApi.getTenantPackageList()
})

/** 租户数据源与集群隔离状态 */
const bindingMap = ref<Record<string, TenantDataSourceBindVO>>({})
const loadBindings = async () => {
  try {
    const bindings = await getTenantDataSourceBindingList()
    const map: Record<string, TenantDataSourceBindVO> = {}
    ;(bindings || []).forEach((item) => {
      map[String(item.tenantId)] = item
    })
    bindingMap.value = map
  } catch {
    // 兼容未授权或无路由记录场景，回退展示默认共享池
  }
}
const getBinding = (tenantId: string | number) => bindingMap.value[String(tenantId)]
const isolationModeLabel = (mode?: string) => {
  if (mode === 'CELL_POOL') return t('ui.groupedPool')
  if (mode === 'DEDICATED_DB') return t('ui.dedicatedDb')
  if (mode === 'REMOTE_DEDICATED') return t('ui.remoteDb')
  return t('ui.sharedPool')
}
const isolationTagType = (mode?: string) => {
  if (mode === 'REMOTE_DEDICATED') return 'danger'
  if (mode === 'DEDICATED_DB') return 'warning'
  if (mode === 'CELL_POOL') return 'success'
  return 'info'
}
const dataSourceBindRef = ref()
const openDataSourceBind = (row: TenantApi.TenantVO) => {
  dataSourceBindRef.value.open(row)
}

/** 登录页低代码装修 */
const loginDesignRef = ref()
const openLoginDesign = (row: TenantApi.TenantVO) => {
  loginDesignRef.value.open(row)
}
</script>

<style lang="scss" scoped>
:deep(.tenant-reset-password-button.el-button.is-link) {
  padding: 4px 7px;
  border-radius: 6px;
  color: var(--el-color-warning);
  transition:
    color 0.2s ease,
    background-color 0.2s ease;
}

:deep(.tenant-reset-password-button.el-button.is-link:hover),
:deep(.tenant-reset-password-button.el-button.is-link:focus-visible) {
  color: var(--el-color-warning-dark-2);
  background-color: var(--el-color-warning-light-9);
}

:deep(.tenant-reset-password-button.el-button.is-link:active) {
  color: var(--el-color-warning-dark-2);
  background-color: var(--el-color-warning-light-8);
}
</style>
