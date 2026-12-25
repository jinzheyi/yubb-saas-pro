<template>
  <Dialog
    v-model="dialogVisible"
    :title="`终端配置 - ${tenantName || '租户 #' + tenantId}`"
    width="50%"
    scroll
    maxHeight="520px"
  >
    <el-alert
      class="mb-15px"
      type="info"
      :closable="false"
      :title="$t('v.k0589')"
      :description="$t('v.k0442')"
      show-icon
    />
    <el-form label-width="170px" label-position="right" v-loading="loading">
      <el-tabs v-model="activeTab">
        <el-tab-pane
          v-for="item in terminalList"
          :key="item.clientId"
          :label="item.label"
          :name="item.clientId"
        >
          <!-- 全局默认参考值 -->
          <el-descriptions :column="3" border size="small" class="mb-15px">
            <el-descriptions-item :label="$t('v.k0119')">
              {{ formatDuration(globalDefaults[item.clientId]?.accessTokenValiditySeconds) }}
            </el-descriptions-item>
            <el-descriptions-item :label="$t('v.k0120')">
              {{ formatDuration(globalDefaults[item.clientId]?.refreshTokenValiditySeconds) }}
            </el-descriptions-item>
            <el-descriptions-item :label="$t('v.k0122')">
              {{ globalDefaults[item.clientId]?.redirectUris?.length ?? '-' }}
            </el-descriptions-item>
          </el-descriptions>

          <template v-if="!item.override">
            <el-empty :description="$t('v.k0443')" :image-size="60">
              <el-button type="primary" plain @click="initOverride(item)">
                {{ $t('v.k0076') }}
              </el-button>
            </el-empty>
          </template>
          <template v-else>
            <el-form-item :label="$t('v.k0553')">
              <el-radio-group v-model="item.override.status">
                <el-radio :value="0">{{ $t('v.k0301') }}</el-radio>
                <el-radio :value="1">
                  {{ $t('v.k0114') }}
                  <el-tooltip
                    :content="$t('v.k0115')"
                    placement="top"
                  >
                    <Icon icon="ep:question-filled" class="ml-2px text-gray-400" />
                  </el-tooltip>
                </el-radio>
              </el-radio-group>
            </el-form-item>
            <el-form-item :label="$t('v.k0014')">
              <el-input-number
                v-model="item.override.accessTokenValiditySeconds"
                :min="60"
                :step="300"
                controls-position="right"
              />
              <span class="ml-8px text-gray-400">{{ $t('v.k0531') }}</span>
            </el-form-item>
            <el-form-item :label="$t('v.k0032')">
              <el-input-number
                v-model="item.override.refreshTokenValiditySeconds"
                :min="300"
                :step="3600"
                controls-position="right"
              />
              <span class="ml-8px text-gray-400">{{ $t('v.k0531') }}</span>
            </el-form-item>
            <el-form-item :label="$t('v.k0250')">
              <el-input
                v-model="item.override.secret"
                :placeholder="$t('v.k0505')"
                clearable
                show-password
              />
            </el-form-item>
            <el-form-item :label="$t('v.k0787')">
              <el-input
                v-model="item.redirectUrisText"
                type="textarea"
                :rows="4"
                :autosize="{ minRows: 4, maxRows: 10 }"
                :placeholder="$t('v.k0469')"
              />
            </el-form-item>
            <div class="text-right">
              <el-button type="danger" plain @click="handleRemoveOverride(item)">
                {{ $t('v.k0476') }}
              </el-button>
            </div>
          </template>
        </el-tab-pane>
      </el-tabs>
    </el-form>
    <template #footer>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
      <el-button type="primary" :disabled="loading" @click="handleSave">{{ $t('v.k0103') }}</el-button>
    </template>
  </Dialog>
</template>

<script lang="ts" setup>
import * as TenantClientApi from '@/api/system/oauth2/tenantClient'
import * as ClientApi from '@/api/system/oauth2/client'
import type { TenantOAuth2ClientVO } from '@/api/system/oauth2/tenantClient'

defineOptions({ name: 'TenantTerminalConfigForm' })

const message = useMessage()

const dialogVisible = ref(false)
const loading = ref(false)
const tenantId = ref<number>()
const tenantName = ref('')

const activeTab = ref('tenant')

interface TerminalItem {
  clientId: string
  label: string
  override: TenantOAuth2ClientVO | null
  redirectUrisText: string
}

const terminalList = ref<TerminalItem[]>([
  { clientId: 'tenant', label: '租户 PC', override: null, redirectUrisText: '' },
  { clientId: 'tenant_im_uniappx', label: 'IM 移动端', override: null, redirectUrisText: '' }
])

/** 全局默认配置（clientId → 配置），用于展示参考值与覆盖预填 */
const globalDefaults = ref<Record<string, ClientApi.OAuth2ClientVO | undefined>>({})

/** 打开弹窗 */
const open = async (rowTenantId: number, rowTenantName?: string) => {
  tenantId.value = rowTenantId
  tenantName.value = rowTenantName || ''
  dialogVisible.value = true
  activeTab.value = 'tenant'
  await Promise.all([loadData(), loadGlobalDefaults()])
}

/** 加载租户当前覆盖配置 */
const loadData = async () => {
  loading.value = true
  terminalList.value.forEach((item) => {
    item.override = null
    item.redirectUrisText = ''
  })
  try {
    const list: TenantOAuth2ClientVO[] = await TenantClientApi.getTenantOAuth2ClientListByTenantId(
      tenantId.value!
    )
    list.forEach((row) => {
      const item = terminalList.value.find((i) => i.clientId === row.clientId)
      if (item) {
        item.override = row
        item.redirectUrisText = (row.redirectUris || []).join('\n')
      }
    })
  } finally {
    loading.value = false
  }
}

/** 加载全局默认配置（同权限 system:oauth2-client:query） */
const loadGlobalDefaults = async () => {
  try {
    const data = await ClientApi.getOAuth2ClientPage({ pageNo: 1, pageSize: 100 })
    const map: Record<string, ClientApi.OAuth2ClientVO | undefined> = {}
    data.list.forEach((client) => {
      if (terminalList.value.some((i) => i.clientId === client.clientId)) {
        map[client.clientId] = client
      }
    })
    globalDefaults.value = map
  } catch {
    // 全局默认值仅作参考展示，加载失败不阻断主流程
  }
}

/** 为终端创建覆盖配置（按全局默认值预填，取不到时用通用兜底值） */
const initOverride = (item: TerminalItem) => {
  const global = globalDefaults.value[item.clientId]
  item.override = {
    tenantId: tenantId.value!,
    clientId: item.clientId,
    status: 0,
    accessTokenValiditySeconds: global?.accessTokenValiditySeconds ?? 1800,
    refreshTokenValiditySeconds: global?.refreshTokenValiditySeconds ?? 43200,
    secret: undefined,
    name: undefined
  }
  item.redirectUrisText = (global?.redirectUris || []).join('\n')
}

/** 保存（仅保存已有覆盖配置的终端） */
const handleSave = async () => {
  const overrides = terminalList.value.filter((item) => item.override)
  if (!overrides.length) {
    message.warning('尚无覆盖配置，可直接关闭弹窗')
    return
  }
  // 前置校验：Refresh 有效期必须大于 Access 有效期（与后端校验一致）
  for (const item of overrides) {
    const override = item.override!
    if (override.refreshTokenValiditySeconds <= override.accessTokenValiditySeconds) {
      message.warning(`「${item.label}」的 Refresh Token 有效期必须大于 Access Token 有效期`)
      activeTab.value = item.clientId
      return
    }
  }
  loading.value = true
  try {
    for (const item of overrides) {
      const override = item.override!
      override.secret = override.secret?.trim() || undefined
      override.redirectUris = item.redirectUrisText
        .split('\n')
        .map((s) => s.trim())
        .filter((s) => s.length > 0)
      await TenantClientApi.saveTenantOAuth2Client(override)
    }
    message.success('保存成功，配置即时生效（缓存已刷新）')
    await loadData()
    emits('success')
    dialogVisible.value = false
  } finally {
    loading.value = false
  }
}

/** 清除覆盖配置 */
const handleRemoveOverride = async (item: TerminalItem) => {
  try {
    await message.delConfirm(`确认清除「${item.label}」的覆盖配置？清除后该终端回退全局默认。`)
    await TenantClientApi.deleteTenantOAuth2Client(item.override!.id!)
    message.success('已清除，该终端回退全局默认')
    item.override = null
    item.redirectUrisText = ''
    emits('success')
  } catch {}
}

/** 秒数 → 人性化展示 */
const formatDuration = (seconds?: number) => {
  if (seconds == null) return '-'
  if (seconds % 86400 === 0) return `${seconds / 86400} 天`
  if (seconds % 3600 === 0) return `${seconds / 3600} 小时`
  if (seconds % 60 === 0) return `${seconds / 60} 分钟`
  return `${seconds} 秒`
}

const emits = defineEmits(['success'])
defineExpose({ open })
</script>
