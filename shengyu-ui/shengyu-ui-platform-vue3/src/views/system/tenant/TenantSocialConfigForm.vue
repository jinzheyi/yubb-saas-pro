<template>
  <Dialog
    v-model="dialogVisible"
    :title="`${t('ui.socialConfig')} - ${tenantName}`"
    width="680px"
  >
    <el-alert
      type="info"
      :closable="false"
      show-icon
      class="mb-4"
      :title="locale === 'en'
        ? 'Configure independent DingTalk / WeCom OAuth apps for this tenant. When not configured or disabled, the tenant automatically falls back to the platform global configuration.'
        : '可为该租户配置独立的钉钉 / 企业微信自建应用凭证；未配置或禁用时，自动回退使用平台全局默认配置。'"
    />

    <el-tabs v-model="activeType" v-loading="loading">
      <el-tab-pane
        v-for="tab in PROVIDERS"
        :key="tab.socialType"
        :label="locale === 'en' ? tab.enLabel : tab.zhLabel"
        :name="String(tab.socialType)"
      >
        <el-form
          :ref="(el) => (formRefs[tab.socialType] = el)"
          :model="forms[tab.socialType]"
          :rules="getRules(tab.socialType)"
          label-width="165px"
          class="mt-2 pr-2"
        >
          <el-form-item :label="$t('ui.appName')" prop="name">
            <el-input
              v-model="forms[tab.socialType].name"
              :placeholder="locale === 'en' ? 'e.g. Acme DingTalk Login' : '例如：XX企业钉钉登录'"
            />
          </el-form-item>

          <el-form-item prop="clientId">
            <template #label>
              <span class="inline-flex items-center gap-1">
                <span>{{ tab.socialType === 30 ? 'CorpID' : 'AppKey / ClientId' }}</span>
                <el-tooltip
                  :content="tab.socialType === 30
                    ? (locale === 'en' ? 'Enterprise WeCom CorpID' : '企业微信后台「我的企业」中的企业 ID（CorpID）')
                    : (locale === 'en' ? 'DingTalk Open Platform AppKey / ClientId' : '钉钉开放平台应用凭证中的 AppKey / ClientId')"
                  placement="top"
                >
                  <Icon icon="ep:question-filled" />
                </el-tooltip>
              </span>
            </template>
            <el-input v-model="forms[tab.socialType].clientId" clearable />
          </el-form-item>

          <el-form-item prop="clientSecret">
            <template #label>
              <span class="inline-flex items-center gap-1">
                <span>{{ tab.socialType === 30 ? 'Secret' : 'AppSecret' }}</span>
                <el-tooltip
                  :content="locale === 'en' ? 'Application Secret key' : '对应三方开放平台的应用密钥 Secret'"
                  placement="top"
                >
                  <Icon icon="ep:question-filled" />
                </el-tooltip>
              </span>
            </template>
            <el-input
              v-model="forms[tab.socialType].clientSecret"
              type="password"
              show-password
              clearable
            />
          </el-form-item>

          <el-form-item v-if="tab.socialType === 30" prop="agentId">
            <template #label>
              <span class="inline-flex items-center gap-1">
                <span>AgentId</span>
                <el-tooltip
                  :content="locale === 'en' ? 'WeCom self-built web app AgentId (required)' : '企业微信自建网页应用 AgentId（必填）'"
                  placement="top"
                >
                  <Icon icon="ep:question-filled" />
                </el-tooltip>
              </span>
            </template>
            <el-input v-model="forms[tab.socialType].agentId" clearable />
          </el-form-item>

          <el-form-item :label="$t('ui.status')" prop="status">
            <el-radio-group v-model="forms[tab.socialType].status">
              <el-radio
                v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
                :key="dict.value"
                :value="dict.value"
              >
                {{ dict.label }}
              </el-radio>
            </el-radio-group>
          </el-form-item>

        </el-form>
      </el-tab-pane>
    </el-tabs>

    <template #footer>
      <el-button
        v-if="forms[Number(activeType)]?.id"
        type="danger"
        plain
        :loading="saving"
        @click="handleDelete(Number(activeType))"
      >
        {{ locale === 'en' ? 'Clear Override (Use Platform Default)' : '恢复平台默认' }}
      </el-button>
      <el-button type="primary" :loading="saving" @click="handleSave(Number(activeType))">
        {{ $t('common.ok') }}
      </el-button>
      <el-button @click="dialogVisible = false">{{ $t('common.close') }}</el-button>
    </template>
  </Dialog>
</template>

<script lang="ts" setup>
import { DICT_TYPE, getIntDictOptions } from '@/utils/dict'
import * as SocialClientApi from '@/api/system/social/client'

defineOptions({ name: 'TenantSocialConfigForm' })

const { t, locale } = useI18n()
const message = useMessage()

const PROVIDERS = [
  { socialType: 20, zhLabel: '钉钉', enLabel: 'DingTalk' },
  { socialType: 30, zhLabel: '企业微信', enLabel: 'WeCom' }
]

const dialogVisible = ref(false)
const loading = ref(false)
const saving = ref(false)
const tenantId = ref<number | string>('')
const tenantName = ref('')
const activeType = ref('20')
const formRefs = reactive<Record<number, any>>({})

const createEmptyForm = (socialType: number): SocialClientApi.SocialClientVO => ({
  id: undefined,
  tenantId: Number(tenantId.value) || undefined,
  name: '',
  socialType,
  userType: 2,
  clientId: '',
  clientSecret: '',
  agentId: '',
  status: 0
})

const forms = reactive<Record<number, SocialClientApi.SocialClientVO>>({
  20: createEmptyForm(20),
  30: createEmptyForm(30)
})

const getRules = (socialType: number) => ({
  name: [{ required: true, message: t('common.inputText'), trigger: 'blur' }],
  clientId: [{ required: true, message: t('common.inputText'), trigger: 'blur' }],
  clientSecret: [{ required: true, message: t('common.inputText'), trigger: 'blur' }],
  agentId:
    socialType === 30 ? [{ required: true, message: t('common.inputText'), trigger: 'blur' }] : []
})

const loadList = async () => {
  loading.value = true
  try {
    forms[20] = createEmptyForm(20)
    forms[30] = createEmptyForm(30)
    const list = await SocialClientApi.getTenantSocialClientList(tenantId.value)
    for (const item of list || []) {
      if (item.socialType === 20 || item.socialType === 30) {
        forms[item.socialType] = {
          id: item.id,
          tenantId: Number(tenantId.value),
          name: item.name,
          socialType: item.socialType,
          userType: 2,
          clientId: item.clientId,
          clientSecret: item.clientSecret,
          agentId: item.agentId || '',
          status: item.status
        }
      }
    }
  } finally {
    loading.value = false
  }
}

const open = async (id: number | string, name: string) => {
  tenantId.value = id
  tenantName.value = name
  activeType.value = '20'
  dialogVisible.value = true
  await loadList()
}

const handleSave = async (socialType: number) => {
  const formEl = formRefs[socialType]
  if (formEl) {
    const valid = await formEl.validate().catch(() => false)
    if (!valid) return
  }
  saving.value = true
  try {
    await SocialClientApi.saveTenantSocialClient({
      ...forms[socialType],
      tenantId: Number(tenantId.value),
      socialType,
      userType: 2
    })
    message.success(t('common.updateSuccess'))
    await loadList()
  } finally {
    saving.value = false
  }
}

const handleDelete = async (socialType: number) => {
  const id = forms[socialType].id
  if (!id) return
  try {
    await message.delConfirm()
    saving.value = true
    await SocialClientApi.deleteTenantSocialClient(id)
    message.success(t('common.delSuccess'))
    await loadList()
  } catch {
  } finally {
    saving.value = false
  }
}

defineExpose({ open })
</script>
