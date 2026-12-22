import { Ref } from 'vue'
import * as LoginApi from '@/api/login'
import * as authUtil from '@/utils/auth'

export enum LoginStateEnum {
  LOGIN,
  REGISTER,
  RESET_PASSWORD,
  MOBILE,
  QR_CODE,
  SSO
}

export interface TenantLoginConfig {
  tenantId?: number
  tenantName?: string
  overrideGlobal?: boolean
  captchaEnable?: boolean
  primaryLoginMode: 'email' | 'mobile'
  enableEmailLogin: boolean
  enableSmsLogin: boolean
  enableQrLogin: boolean
  enableSocialLogin: boolean
  resetPasswordMode: 'email' | 'mobile'
  registerMode: 'email' | 'mobile'
  customStyleEnable?: boolean
  layoutStyle?: 'classic-split' | 'centered-glass' | 'minimal-tech'
  systemTitle?: string
  logoUrl?: string
  backgroundUrl?: string
  backgroundColor?: string
  primaryColor?: string
  cardOpacity?: number
  cardBlur?: number
  welcomeTitle?: string
  welcomeSubtitle?: string
  footerText?: string
}

const currentState = ref(LoginStateEnum.LOGIN)
const loginConfig = ref<TenantLoginConfig>({
  captchaEnable: import.meta.env.VITE_APP_CAPTCHA_ENABLE !== 'false',
  primaryLoginMode: 'email',
  enableEmailLogin: true,
  enableSmsLogin: false,
  enableQrLogin: true,
  enableSocialLogin: true,
  resetPasswordMode: 'email',
  registerMode: 'email',
  customStyleEnable: false,
  layoutStyle: 'classic-split'
})

let loadPromise: Promise<void> | null = null

export function useLoginConfig() {
  const loadLoginConfig = async (force = false) => {
    if (loadPromise && !force) {
      return loadPromise
    }
    loadPromise = (async () => {
      try {
        const searchParams = new URLSearchParams(window.location.search)
        const queryTenantId = searchParams.get('tenantId') || undefined
        if (queryTenantId) {
          authUtil.setTenantId(queryTenantId as any)
        }
        const res = await LoginApi.getLoginConfig({
          tenantId: queryTenantId,
          website: window.location.host
        })
        if (res) {
          loginConfig.value = { ...loginConfig.value, ...res }
          if (loginConfig.value.customStyleEnable && loginConfig.value.primaryColor) {
            document.documentElement.style.setProperty('--el-color-primary', loginConfig.value.primaryColor)
          }
          if (
            currentState.value === LoginStateEnum.LOGIN &&
            loginConfig.value.primaryLoginMode === 'mobile' &&
            loginConfig.value.enableSmsLogin
          ) {
            currentState.value = LoginStateEnum.MOBILE
          }
        }
      } catch {
        // 获取失败时使用默认兜底策略，不阻断登录
      }
    })()
    return loadPromise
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
