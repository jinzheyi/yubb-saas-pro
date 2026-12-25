<template>
  <Form
    v-show="getShow"
    :rules="rules"
    :schema="schema"
    class="dark:(border-1 border-[var(--el-border-color)] border-solid)"
    hide-required-asterisk
    label-position="top"
    size="large"
    @register="register"
  >
    <template #title>
      <LoginFormTitle style="width: 100%" />
    </template>

    <template #emailCode="form">
      <div class="w-[100%] flex gap-8px">
        <el-input
          v-model="form['emailCode']"
          maxlength="6"
          :placeholder="t('login.codePlaceholder')"
        />
        <el-button
          :disabled="codeCountdown > 0 || sendingCode"
          :loading="sendingCode"
          type="primary"
          plain
          @click="handleSendEmailCode"
        >
          {{ codeCountdown > 0 ? `${codeCountdown}s` : t('login.getSmsCode') }}
        </el-button>
      </div>
    </template>

    <template #register>
      <div class="w-[100%]">
        <XButton
          :loading="loading"
          :title="t('login.register')"
          class="w-[100%]"
          type="primary"
          @click="loginRegister()"
        />
      </div>
      <div class="mt-15px w-[100%]">
        <XButton :title="t('login.hasUser')" class="w-[100%]" @click="handleBackLogin()" />
      </div>
    </template>
  </Form>
</template>
<script lang="ts" setup>
import type { FormRules } from 'element-plus'

import { useForm } from '@/hooks/web/useForm'
import { useValidator } from '@/hooks/web/useValidator'
import { useMessage } from '@/hooks/web/useMessage'
import { useLocaleStore } from '@/store/modules/locale'
import * as LoginApi from '@/api/login'
import LoginFormTitle from './LoginFormTitle.vue'
import { LoginStateEnum, useLoginState } from './useLogin'
import { FormSchema } from '@/types/form'

defineOptions({ name: 'RegisterForm' })

const { t } = useI18n()
const message = useMessage()
const localeStore = useLocaleStore()
const isEn = computed(() => localeStore.getCurrentLocale?.lang === 'en')
const { required } = useValidator()
const { register, elFormRef, getFormData } = useForm()
const { handleBackLogin, getLoginState } = useLoginState()
const getShow = computed(() => unref(getLoginState) === LoginStateEnum.REGISTER)

const schema = computed<FormSchema[]>(() => [
  {
    field: 'title',
    colProps: {
      span: 24
    }
  },
  {
    field: 'tenantName',
    label: isEn.value ? 'Company / Tenant Name' : '企业名称',
    value: '',
    component: 'Input',
    colProps: {
      span: 24
    },
    componentProps: {
      maxlength: 30,
      placeholder: isEn.value ? 'Enter your company or workspace name' : '请输入要创建的企业名称'
    }
  },
  {
    field: 'nickname',
    label: isEn.value ? 'Admin Nickname' : '联系人昵称',
    value: '',
    component: 'Input',
    colProps: {
      span: 24
    },
    componentProps: {
      maxlength: 30,
      placeholder: isEn.value ? 'Enter your name' : '请输入您的姓名或昵称'
    }
  },
  {
    field: 'username',
    label: isEn.value ? 'Email Account' : '邮箱账号',
    value: '',
    component: 'Input',
    colProps: {
      span: 24
    },
    componentProps: {
      maxlength: 50,
      placeholder: isEn.value ? 'Enter email (initial password will be emailed)' : '请输入邮箱（初始登录密码将发送至此邮箱）'
    }
  },
  {
    field: 'emailCode',
    label: isEn.value ? 'Email Verification Code' : '邮箱验证码',
    value: '',
    colProps: {
      span: 24
    }
  },
  {
    field: 'mobile',
    label: isEn.value ? 'Mobile (Optional)' : '手机号码（选填）',
    value: '',
    component: 'Input',
    colProps: {
      span: 24
    },
    componentProps: {
      maxlength: 11,
      placeholder: isEn.value ? 'Optional contact phone' : '选填，便于找回或联系'
    }
  },
  {
    field: 'register',
    colProps: {
      span: 24
    }
  }
])

const rules = computed<FormRules>(() => ({
  tenantName: [required()],
  nickname: [required()],
  username: [
    required(),
    {
      type: 'email',
      message: isEn.value ? 'Please enter a valid email address' : '请输入正确的邮箱格式',
      trigger: 'blur'
    }
  ],
  emailCode: [required()]
}))

const loading = ref(false)
const sendingCode = ref(false)
const codeCountdown = ref(0)
let countdownTimer: ReturnType<typeof setInterval> | null = null

const startCountdown = () => {
  if (countdownTimer) clearInterval(countdownTimer)
  codeCountdown.value = 60
  countdownTimer = setInterval(() => {
    codeCountdown.value -= 1
    if (codeCountdown.value <= 0 && countdownTimer) {
      clearInterval(countdownTimer)
      countdownTimer = null
    }
  }, 1000)
}

onUnmounted(() => {
  if (countdownTimer) clearInterval(countdownTimer)
})

const handleSendEmailCode = async () => {
  const formData = await getFormData()
  const email = String(formData?.username || '').trim()
  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    message.warning(isEn.value ? 'Please enter a valid email first' : '请先输入正确的邮箱账号')
    return
  }
  sendingCode.value = true
  try {
    await LoginApi.sendRegisterEmailCode(email)
    message.success(isEn.value ? 'Verification code sent to your email' : '验证码已发送至您的邮箱')
    startCountdown()
  } finally {
    sendingCode.value = false
  }
}

const loginRegister = async () => {
  const formRef = unref(elFormRef)
  formRef?.validate(async (valid) => {
    if (!valid) return
    loading.value = true
    try {
      const formData = await getFormData()
      const res = await LoginApi.registerTenant({
        username: String(formData.username || '').trim(),
        emailCode: String(formData.emailCode || '').trim(),
        nickname: String(formData.nickname || '').trim(),
        tenantName: String(formData.tenantName || '').trim(),
        mobile: formData.mobile ? String(formData.mobile).trim() : undefined,
        deviceType: 1,
        deviceId: 'web-admin',
        clientVersion: '2.0.0'
      })
      message.success(
        res?.message ||
          (isEn.value
            ? 'Tenant created! Please check your email for the initial password.'
            : '企业已创建，请使用邮箱和密码登录')
      )
      handleBackLogin()
    } finally {
      loading.value = false
    }
  })
}
</script>
