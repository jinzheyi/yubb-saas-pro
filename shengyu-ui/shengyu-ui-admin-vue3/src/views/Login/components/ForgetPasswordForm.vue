<template>
  <el-form
    v-show="getShow"
    ref="formForgetPassword"
    :model="formData"
    :rules="rules"
    class="login-form"
    label-position="top"
    label-width="120px"
    size="large"
  >
    <el-row style="margin-right: -10px; margin-left: -10px">
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item>
          <LoginFormTitle style="width: 100%" />
        </el-form-item>
      </el-col>
      <el-col v-if="isEmailMode" :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item prop="email">
          <el-input
            v-model="formData.email"
            placeholder="请输入注册邮箱"
            :prefix-icon="emailIcon"
          />
        </el-form-item>
      </el-col>
      <el-col v-else :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item prop="mobile">
          <el-input
            v-model="formData.mobile"
            :placeholder="t('login.mobilePlaceholder')"
            :prefix-icon="mobileIcon"
          />
        </el-form-item>
      </el-col>
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item prop="code">
          <el-row :gutter="5" justify="space-between" style="width: 100%">
            <el-col :span="24">
              <el-input
                v-model="formData.code"
                :placeholder="isEmailMode ? '请输入邮箱验证码' : t('login.codePlaceholder')"
                :prefix-icon="codeIcon"
              >
                <template #append>
                  <span
                    v-if="countdown <= 0"
                    class="cursor-pointer text-[#409eff]"
                    @click="handleSendCode"
                  >
                    {{ t('login.getSmsCode') }}
                  </span>
                  <span v-else class="text-gray-400">
                    {{ `${countdown}s` }}
                  </span>
                </template>
              </el-input>
            </el-col>
          </el-row>
        </el-form-item>
      </el-col>
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item prop="password">
          <el-input
            v-model="formData.password"
            :placeholder="t('login.passwordPlaceholder')"
            :prefix-icon="lockIcon"
            show-password
            type="password"
          />
        </el-form-item>
      </el-col>
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item prop="confirmPassword">
          <el-input
            v-model="formData.confirmPassword"
            :placeholder="t('login.checkPassword')"
            :prefix-icon="lockIcon"
            show-password
            type="password"
          />
        </el-form-item>
      </el-col>
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item>
          <XButton
            :loading="loading"
            :title="t('common.ok')"
            class="w-[100%]"
            type="primary"
            @click="handleResetPassword()"
          />
        </el-form-item>
      </el-col>
      <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
        <el-form-item>
          <XButton :title="t('login.backLogin')" class="w-[100%]" @click="handleBackLogin()" />
        </el-form-item>
      </el-col>
    </el-row>
  </el-form>
</template>
<script lang="ts" setup>
import { useIcon } from '@/hooks/web/useIcon'
import * as LoginApi from '@/api/login'
import LoginFormTitle from './LoginFormTitle.vue'
import { LoginStateEnum, useFormValid, useLoginConfig, useLoginState } from './useLogin'

defineOptions({ name: 'ForgetPasswordForm' })

const { t } = useI18n()
const message = useMessage()
const { handleBackLogin, getLoginState } = useLoginState()
const { loginConfig } = useLoginConfig()
const getShow = computed(() => unref(getLoginState) === LoginStateEnum.RESET_PASSWORD)
const isEmailMode = computed(() => loginConfig.value.resetPasswordMode !== 'mobile')

const emailIcon = useIcon({ icon: 'ep:message' })
const mobileIcon = useIcon({ icon: 'ep:iphone' })
const codeIcon = useIcon({ icon: 'ep:key' })
const lockIcon = useIcon({ icon: 'ep:lock' })

const formForgetPassword = ref()
const { validForm } = useFormValid(formForgetPassword)
const loading = ref(false)
const countdown = ref(0)
let timer: ReturnType<typeof setInterval> | null = null

const formData = reactive({
  email: '',
  mobile: '',
  code: '',
  password: '',
  confirmPassword: ''
})

const rules = computed(() => ({
  email: isEmailMode.value
    ? [
        { required: true, message: '请输入注册邮箱', trigger: 'blur' },
        { type: 'email', message: '请输入正确的邮箱地址', trigger: 'blur' }
      ]
    : [],
  mobile: !isEmailMode.value
    ? [{ required: true, message: t('login.mobilePlaceholder'), trigger: 'blur' }]
    : [],
  code: [{ required: true, message: t('login.codePlaceholder'), trigger: 'blur' }],
  password: [
    { required: true, message: t('login.passwordPlaceholder'), trigger: 'blur' },
    { min: 4, max: 32, message: '密码长度需在 4-32 位之间', trigger: 'blur' }
  ],
  confirmPassword: [
    { required: true, message: t('login.checkPassword'), trigger: 'blur' },
    {
      validator: (_rule: any, value: string, callback: any) => {
        if (value !== formData.password) {
          callback(new Error(t('login.diffPwd')))
        } else {
          callback()
        }
      },
      trigger: 'blur'
    }
  ]
}))

const handleSendCode = async () => {
  if (isEmailMode.value) {
    if (!formData.email) {
      message.warning('请输入注册邮箱')
      return
    }
    await LoginApi.sendResetEmailCode(formData.email)
    message.success('验证码已发送至邮箱，请注意查收')
  } else {
    if (!formData.mobile) {
      message.warning(t('login.mobilePlaceholder'))
      return
    }
    await LoginApi.sendSmsCode({ mobile: formData.mobile, scene: 21 })
    message.success(t('login.SmsSendMsg'))
  }
  countdown.value = 60
  if (timer) clearInterval(timer)
  timer = setInterval(() => {
    countdown.value--
    if (countdown.value <= 0 && timer) {
      clearInterval(timer)
      timer = null
    }
  }, 1000)
}

const handleResetPassword = async () => {
  const valid = await validForm()
  if (!valid) return
  loading.value = true
  try {
    await LoginApi.resetPassword({
      email: isEmailMode.value ? formData.email : undefined,
      mobile: !isEmailMode.value ? formData.mobile : undefined,
      code: formData.code,
      password: formData.password
    })
    message.success('密码重置成功，请使用新密码登录')
    handleBackLogin()
  } finally {
    loading.value = false
  }
}

onBeforeUnmount(() => {
  if (timer) clearInterval(timer)
})
</script>
