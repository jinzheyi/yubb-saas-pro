<template>
  <ContentWrap class="mb-16px">
    <template #header>
      <div class="flex items-center justify-between">
        <span class="font-bold text-15px">{{ $t('v.k0284') }}</span>
        <el-tag type="success" size="small">{{ $t('v.k0071') }}</el-tag>
      </div>
    </template>
    <el-alert
      class="mb-16px"
      :title="$t('v.k0468')"
      type="warning"
      :closable="false"
      show-icon
    />
    <el-form v-loading="platformLoading" :model="platformForm" label-width="200px" style="max-width: 720px">
      <el-form-item prop="captchaEnable">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0283') }}
            <el-tooltip
              :content="$t('v.k0358')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="platformForm.captchaEnable" />
      </el-form-item>
      <el-form-item>
        <el-button
          v-hasPermi="['infra:config:update']"
          type="primary"
          :loading="platformSaving"
          @click="handleSavePlatform"
        >
          {{ $t('v.k0105') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <ContentWrap>
    <template #header>
      <div class="flex items-center justify-between">
        <span class="font-bold text-15px">{{ $t('v.k0536') }}</span>
        <el-tag type="info" size="small">{{ $t('v.k0437') }}</el-tag>
      </div>
    </template>
    <el-alert
      class="mb-16px"
      :title="$t('v.k0604')"
      type="info"
      :closable="false"
      show-icon
    />
    <el-form
      ref="formRef"
      v-loading="loading"
      :model="formData"
      label-width="200px"
      style="max-width: 760px"
    >
      <el-form-item prop="captchaEnable">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0538') }}
            <el-tooltip
              :content="$t('v.k0359')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.captchaEnable" />
      </el-form-item>

      <el-form-item prop="primaryLoginMode">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0541') }}
            <el-tooltip
              :content="$t('v.k0140')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.primaryLoginMode">
          <el-radio value="email">{{ $t('v.k0781') }}</el-radio>
          <el-radio value="mobile">{{ $t('v.k0328') }}</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item prop="enableEmailLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0202') }}
            <el-tooltip :content="$t('v.k0407')" placement="top">
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableEmailLogin" />
      </el-form-item>

      <el-form-item prop="enableSmsLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0198') }}
            <el-tooltip
              :content="$t('v.k0302')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableSmsLogin" />
      </el-form-item>

      <el-form-item prop="enableQrLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0197') }}
            <el-tooltip :content="$t('v.k0406')" placement="top">
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableQrLogin" />
      </el-form-item>

      <el-form-item prop="enableSocialLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0201') }}
            <el-tooltip :content="$t('v.k0410')" placement="top">
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableSocialLogin" />
      </el-form-item>

      <el-divider />

      <el-form-item prop="resetPasswordMode">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0337') }}
            <el-tooltip
              :content="$t('v.k0532')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.resetPasswordMode">
          <el-radio value="email">{{ $t('v.k0784') }}</el-radio>
          <el-radio value="mobile">{{ $t('v.k0329') }}</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item prop="registerMode">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0572') }}
            <el-tooltip
              :content="$t('v.k0400')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.registerMode">
          <el-radio value="email">{{ $t('v.k0783') }}</el-radio>
          <el-radio value="mobile">{{ $t('v.k0327') }}</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item>
        <el-button
          v-hasPermi="['infra:config:update']"
          type="primary"
          :loading="saving"
          @click="handleSave"
        >
          {{ $t('v.k0107') }}
        </el-button>
        <el-button @click="loadAll">{{ $t('v.k0790') }}</el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>
</template>
<script lang="ts" setup>
import * as TenantLoginConfigApi from '@/api/system/tenantLoginConfig'

defineOptions({ name: 'PlatformTenantLoginConfig' })

const message = useMessage()
const platformLoading = ref(false)
const platformSaving = ref(false)
const loading = ref(false)
const saving = ref(false)

const platformForm = ref<TenantLoginConfigApi.PlatformLoginConfigVO>({
  captchaEnable: true
})

const formData = ref<TenantLoginConfigApi.TenantLoginConfigVO>({
  captchaEnable: true,
  primaryLoginMode: 'email',
  enableEmailLogin: true,
  enableSmsLogin: false,
  enableQrLogin: true,
  enableSocialLogin: true,
  resetPasswordMode: 'email',
  registerMode: 'email'
})

const loadAll = async () => {
  platformLoading.value = true
  loading.value = true
  try {
    const [pRes, tRes] = await Promise.all([
      TenantLoginConfigApi.getPlatformLoginConfig(),
      TenantLoginConfigApi.getTenantLoginConfig()
    ])
    if (pRes) {
      platformForm.value = { ...platformForm.value, ...pRes }
    }
    if (tRes) {
      formData.value = { ...formData.value, ...tRes }
    }
  } finally {
    platformLoading.value = false
    loading.value = false
  }
}

const handleSavePlatform = async () => {
  platformSaving.value = true
  try {
    await TenantLoginConfigApi.updatePlatformLoginConfig(platformForm.value)
    message.success('平台端安全配置（platform_config）已保存并实时生效')
  } finally {
    platformSaving.value = false
  }
}

const handleSave = async () => {
  saving.value = true
  try {
    await TenantLoginConfigApi.updateTenantLoginConfig(formData.value)
    message.success('租户全局默认配置已保存，未单独覆写的租户已实时生效')
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  loadAll()
})
</script>
