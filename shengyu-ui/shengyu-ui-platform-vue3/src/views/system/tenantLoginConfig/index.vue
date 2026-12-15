<template>
  <ContentWrap>
    <el-alert
      class="mb-16px"
      title="动态配置说明：保存后立即对租户 Web 端与 Flutter App 端生效，无需重启后端服务。默认以「邮箱账号」为主入口以降低短信通道成本。"
      type="info"
      :closable="false"
      show-icon
    />
    <el-form
      ref="formRef"
      v-loading="loading"
      :model="formData"
      label-width="180px"
      style="max-width: 720px"
    >
      <el-form-item prop="primaryLoginMode">
        <template #label>
          <span>
            第一主登录方式
            <el-tooltip
              content="决定租户 Web 端与 App 端默认展示的首屏登录方式（推荐 email 邮箱密码，零短信成本）"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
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
          <span>
            启用邮箱密码登录
            <el-tooltip content="是否允许租户用户通过邮箱 + 密码登录" placement="top">
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableEmailLogin" />
      </el-form-item>

      <el-form-item prop="enableSmsLogin">
        <template #label>
          <span>
            启用手机验证码登录
            <el-tooltip
              content="开启后将在 Web 端和 App 端展示「手机号登录」入口（需确保短信通道余额与模板正常）"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableSmsLogin" />
      </el-form-item>

      <el-form-item prop="enableQrLogin">
        <template #label>
          <span>
            启用 App 扫码登录
            <el-tooltip content="是否允许 Web 端展示「扫码登录」二维码（由 Flutter App 扫一扫确认）" placement="top">
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableQrLogin" />
      </el-form-item>

      <el-form-item prop="enableSocialLogin">
        <template #label>
          <span>
            启用第三方社交登录
            <el-tooltip content="是否展示企业微信、钉钉等第三方 OAuth 登录图标" placement="top">
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-switch v-model="formData.enableSocialLogin" />
      </el-form-item>

      <el-divider />

      <el-form-item prop="resetPasswordMode">
        <template #label>
          <span>
            找回密码验证方式
            <el-tooltip
              content="租户用户点击「忘记密码」时使用的验证码通道：email（邮箱验证码，默认零成本）或 mobile（短信验证码）"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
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
          <span>
            自助注册验证方式
            <el-tooltip
              content="租户自助注册/加入企业时使用的验证码通道：email（邮箱验证码，默认）或 mobile（短信验证码）"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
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
          保存配置（立即生效）
        </el-button>
        <el-button @click="loadConfig">重置/刷新</el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>
</template>
<script lang="ts" setup>
import * as TenantLoginConfigApi from '@/api/system/tenantLoginConfig'

defineOptions({ name: 'PlatformTenantLoginConfig' })

const message = useMessage()
const loading = ref(false)
const saving = ref(false)

const formData = ref<TenantLoginConfigApi.TenantLoginConfigVO>({
  primaryLoginMode: 'email',
  enableEmailLogin: true,
  enableSmsLogin: false,
  enableQrLogin: true,
  enableSocialLogin: true,
  resetPasswordMode: 'email',
  registerMode: 'email'
})

const loadConfig = async () => {
  loading.value = true
  try {
    const res = await TenantLoginConfigApi.getTenantLoginConfig()
    if (res) {
      formData.value = { ...formData.value, ...res }
    }
  } finally {
    loading.value = false
  }
}

const handleSave = async () => {
  saving.value = true
  try {
    await TenantLoginConfigApi.updateTenantLoginConfig(formData.value)
    message.success('保存成功，租户端已实时生效')
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  loadConfig()
})
</script>
