import { Ref } from 'vue'
import * as LoginApi from '@/api/login'

export enum LoginStateEnum {
  LOGIN,
  REGISTER,
  RESET_PASSWORD,
  MOBILE,
  QR_CODE,
  SSO
}

export interface TenantLoginConfig {
  primaryLoginMode: 'email' | 'mobile'
  enableEmailLogin: boolean
  enableSmsLogin: boolean
  enableQrLogin: boolean
  enableSocialLogin: boolean
  resetPasswordMode: 'email' | 'mobile'
  registerMode: 'email' | 'mobile'
}

const currentState = ref(LoginStateEnum.LOGIN)
const loginConfig = ref<TenantLoginConfig>({
  primaryLoginMode: 'email',
  enableEmailLogin: true,
  enableSmsLogin: false,
  enableQrLogin: true,
  enableSocialLogin: true,
  resetPasswordMode: 'email',
  registerMode: 'email'
})

export function useLoginConfig() {
  const loadLoginConfig = async () => {
    try {
      const res = await LoginApi.getLoginConfig()
      if (res) {
        loginConfig.value = { ...loginConfig.value, ...res }
        if (
          currentState.value === LoginStateEnum.LOGIN &&
          loginConfig.value.primaryLoginMode === 'mobile' &&
          loginConfig.value.enableSmsLogin
        ) {
          currentState.value = LoginStateEnum.MOBILE
        }
      }
    } catch {
      // 获取失败时使用默认邮箱为主策略，不阻断登录
    }
  }
  return {
    loginConfig,
    loadLoginConfig
  }
}

export function useLoginState() {
  function setLoginState(state: LoginStateEnum) {
    currentState.value = state
  }
  const getLoginState = computed(() => currentState.value)

  function handleBackLogin() {
    setLoginState(LoginStateEnum.LOGIN)
  }

  return {
    setLoginState,
    getLoginState,
    handleBackLogin
  }
}

export function useFormValid<T extends Object = any>(formRef: Ref<any>) {
  async function validForm() {
    const form = unref(formRef)
    if (!form) return
    const data = await form.validate()
    return data as T
  }

  return {
    validForm
  }
}
