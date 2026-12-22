<template>
  <ContentWrap class="mb-16px">
    <template #header>
      <div class="flex items-center justify-between">
        <span class="font-bold text-15px">平台端自身登录安全配置（platform_config）</span>
        <el-tag type="success" size="small">不与租户端共享 · 实时下发</el-tag>
      </div>
    </template>
    <el-alert
      class="mb-16px"
      title="此配置通过 platform_config 独立下发给平台运营端登录页（saasadmin），与各租户的验证码策略完全隔离。"
      type="warning"
      :closable="false"
      show-icon
    />
    <el-form v-loading="platformLoading" :model="platformForm" label-width="200px" style="max-width: 720px">
      <el-form-item prop="captchaEnable">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            平台端开启图形滑动验证码
            <el-tooltip
              content="控制平台超级管理员/运营人员登录时是否弹出滑动拼图验证码（仅作用于平台端自身，不影响租户端）。由后台 platform_config 动态下发，前后端始终一致。"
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
          保存平台端安全配置
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <ContentWrap>
    <template #header>
      <div class="flex items-center justify-between">
        <span class="font-bold text-15px">租户端全局默认登录配置（tenant.login.config）</span>
        <el-tag type="info" size="small">未单独覆写的租户默认继承此处配置</el-tag>
      </div>
    </template>
    <el-alert
      class="mb-16px"
      title="说明：此处为所有租户的默认兜底策略；如需为某个客户单独开启/关闭验证码或定制低代码登录页风格，请前往「租户管理 → 登录装修」。"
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
            租户端默认开启图形验证码
            <el-tooltip
              content="控制未单独定制的租户在 Web 登录时是否必须完成图形滑动验证。与平台端 platform_config 完全独立，互不干扰。"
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
            第一主登录方式
            <el-tooltip
              content="决定租户 Web 端与 App 端默认展示的首屏登录方式（推荐 email 邮箱账号密码，零短信通道成本）。"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.primaryLoginMode">
          <el-radio value="email">邮箱账号密码登录（推荐/默认）</el-radio>
          <el-radio value="mobile">手机短信验证码登录</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item prop="enableEmailLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            启用邮箱密码登录
            <el-tooltip content="是否允许租户员工通过邮箱/账号 + 密码登录系统。" placement="top">
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableEmailLogin" />
      </el-form-item>

      <el-form-item prop="enableSmsLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            启用手机验证码登录
            <el-tooltip
              content="开启后将在 Web 端和 App 端展示「手机号登录」入口（需提前在消息中心配置好短信通道与签名模板）。"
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
            启用 App 扫码登录
            <el-tooltip content="是否允许租户 Web 登录页展示二维码，供员工使用「钰信」App 扫一扫确认快捷登录。" placement="top">
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableQrLogin" />
      </el-form-item>

      <el-form-item prop="enableSocialLogin">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            启用第三方社交登录
            <el-tooltip content="是否在租户登录页底部展示微信、钉钉等第三方 OAuth2 快捷登录入口。" placement="top">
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
            找回密码验证方式
            <el-tooltip
              content="租户员工点击「忘记密码」时使用的验证码通道：email（邮箱验证码，零成本）或 mobile（短信验证码）。"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.resetPasswordMode">
          <el-radio value="email">邮箱验证码重置（推荐/默认）</el-radio>
          <el-radio value="mobile">手机短信验证码重置</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item prop="registerMode">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            自助注册验证方式
            <el-tooltip
              content="新用户自助注册或加入企业时使用的验证码通道：email（邮箱验证码）或 mobile（短信验证码）。"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-radio-group v-model="formData.registerMode">
          <el-radio value="email">邮箱验证码注册（推荐/默认）</el-radio>
          <el-radio value="mobile">手机短信验证码注册</el-radio>
        </el-radio-group>
      </el-form-item>

      <el-form-item>
        <el-button
          v-hasPermi="['infra:config:update']"
          type="primary"
          :loading="saving"
          @click="handleSave"
        >
          保存租户全局默认配置
        </el-button>
        <el-button @click="loadAll">重置/刷新</el-button>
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
