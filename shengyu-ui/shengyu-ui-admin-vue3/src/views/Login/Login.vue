<template>
  <!-- 居中毛玻璃 / 极简深色科技模式 -->
  <div
    v-if="isCustomCentered"
    :class="[prefixCls, { 'is-minimal-tech': loginConfig.layoutStyle === 'minimal-tech' }]"
    class="relative h-[100%] w-[100%] flex flex-col justify-between p-24px overflow-auto"
    :style="centeredBgStyle"
  >
    <div class="flex items-center justify-between text-white z-10">
      <div class="flex items-center gap-10px">
        <img v-if="loginConfig.logoUrl" alt="" class="h-42px w-42px rounded-8px object-contain bg-white/90 p-4px" :src="loginConfig.logoUrl" />
        <img v-else alt="" class="h-42px w-42px" src="@/assets/imgs/logo.png" />
        <span class="text-20px font-bold drop-shadow">{{ displayTitle }}</span>
      </div>
      <div class="flex items-center space-x-10px">
        <ThemeSwitch />
        <LocaleDropdown class="text-white" />
      </div>
    </div>

    <div class="m-auto w-full max-w-460px z-10 py-24px">
      <div class="rounded-16px p-28px shadow-2xl border transition-all" :style="centeredCardStyle">
        <div v-if="loginConfig.welcomeTitle || loginConfig.welcomeSubtitle" class="text-center mb-16px">
          <div
            v-if="loginConfig.welcomeTitle"
            class="text-20px font-bold"
            :class="loginConfig.layoutStyle === 'minimal-tech' ? 'text-white' : 'text-gray-800'"
          >
            {{ loginConfig.welcomeTitle }}
          </div>
          <div
            v-if="loginConfig.welcomeSubtitle"
            class="text-13px mt-4px"
            :class="loginConfig.layoutStyle === 'minimal-tech' ? 'text-gray-300' : 'text-gray-500'"
          >
            {{ loginConfig.welcomeSubtitle }}
          </div>
        </div>
        <LoginForm class="w-full" />
        <MobileForm class="w-full" />
        <QrCodeForm class="w-full" />
        <RegisterForm class="w-full" />
        <ForgetPasswordForm class="w-full" />
        <SSOLoginVue class="w-full" />
      </div>
    </div>

    <div class="text-center text-12px text-white/80 z-10">
      {{ loginConfig.footerText || `© ${new Date().getFullYear()} ${displayTitle}` }}
    </div>
  </div>

  <!-- 默认经典左右分栏模式（支持自定义 Logo、标题、左栏背景图/渐变与欢迎语） -->
  <div
    v-else
    :class="prefixCls"
    class="relative h-[100%] lt-md:px-10px lt-sm:px-10px lt-xl:px-10px"
  >
    <div class="relative mx-auto h-full flex">
      <div
        :class="`${prefixCls}__left flex-1 relative p-30px lt-xl:hidden flex flex-col justify-between`"
        :style="splitLeftStyle"
      >
        <!-- 左上角的 logo + 系统标题 -->
        <div class="relative flex items-center" :class="hasCustomSplitBg ? 'text-white' : 'text-[var(--text-color-title)]'">
          <img v-if="loginConfig.customStyleEnable && loginConfig.logoUrl" alt="" class="mr-10px h-48px w-48px rounded-8px object-contain bg-white/90 p-4px" :src="loginConfig.logoUrl" />
          <img v-else alt="" class="mr-10px h-48px w-48px" src="@/assets/imgs/logo.png" />
          <span class="text-20px font-bold">{{ displayTitle }}</span>
        </div>
        <!-- 左边的背景图 + 欢迎语 -->
        <div class="h-[calc(100%-80px)] flex items-center justify-center">
          <TransitionGroup appear enter-active-class="animate__animated animate__bounceInLeft" tag="div">
            <img v-if="!hasCustomSplitBg" key="1" alt="" class="w-350px" src="@/assets/svgs/login-box-bg.svg" />
            <div key="2" class="text-3xl font-bold" :class="hasCustomSplitBg ? 'text-white' : 'text-[var(--text-color-title)]'">
              {{ (loginConfig.customStyleEnable && loginConfig.welcomeTitle) || t('login.welcome') }}
            </div>
            <div key="3" class="mt-5 text-14px font-normal" :class="hasCustomSplitBg ? 'text-white/85' : 'text-[var(--text-color-title)]'">
              {{ (loginConfig.customStyleEnable && loginConfig.welcomeSubtitle) || t('login.message') }}
            </div>
          </TransitionGroup>
        </div>
        <div v-if="loginConfig.customStyleEnable && loginConfig.footerText" class="text-12px" :class="hasCustomSplitBg ? 'text-white/75' : 'text-[var(--text-color-title)]'">
          {{ loginConfig.footerText }}
        </div>
      </div>

      <div class="relative flex-1 p-30px dark:bg-[var(--login-bg-color)] lt-sm:p-10px">
        <div class="flex items-center justify-between text-[var(--text-color-title)] at-2xl:justify-end at-xl:justify-end">
          <div class="flex items-center at-2xl:hidden at-xl:hidden">
            <img v-if="loginConfig.customStyleEnable && loginConfig.logoUrl" alt="" class="mr-10px h-48px w-48px rounded-8px object-contain" :src="loginConfig.logoUrl" />
            <img v-else alt="" class="mr-10px h-48px w-48px" src="@/assets/imgs/logo.png" />
            <span class="text-20px font-bold">{{ displayTitle }}</span>
          </div>
          <div class="flex items-center justify-end space-x-10px">
            <ThemeSwitch />
            <LocaleDropdown class="dark:text-white lt-xl:text-white" />
          </div>
        </div>

        <Transition appear enter-active-class="animate__animated animate__bounceInRight">
          <div class="m-auto h-full w-[100%] flex items-center at-2xl:max-w-500px at-lg:max-w-500px at-md:max-w-500px at-xl:max-w-500px">
            <LoginForm class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
            <MobileForm class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
            <QrCodeForm class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
            <RegisterForm class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
            <ForgetPasswordForm class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
            <SSOLoginVue class="m-auto h-auto p-20px lt-xl:(rounded-6px light:bg-white border border-[#E5E7EB])" />
          </div>
        </Transition>
      </div>
    </div>
  </div>
</template>

<script lang="ts" setup>
import { underlineToHump } from '@/utils'
import { useDesign } from '@/hooks/web/useDesign'
import { useAppStore } from '@/store/modules/app'
import { ThemeSwitch } from '@/layout/components/ThemeSwitch'
import { LocaleDropdown } from '@/layout/components/LocaleDropdown'
import { LoginForm, MobileForm, QrCodeForm, RegisterForm, ForgetPasswordForm, SSOLoginVue } from './components'
import { useLoginConfig } from './components/useLogin'

defineOptions({ name: 'Login' })

const { loginConfig, loadLoginConfig } = useLoginConfig()
onMounted(() => {
  loadLoginConfig()
})

const { t } = useI18n()
const appStore = useAppStore()
const { getPrefixCls } = useDesign()
const prefixCls = getPrefixCls('login')

const displayTitle = computed(() =>
  (loginConfig.value.customStyleEnable && loginConfig.value.systemTitle) || underlineToHump(appStore.getTitle)
)

const isCustomCentered = computed(() =>
  Boolean(
    loginConfig.value.customStyleEnable &&
      (loginConfig.value.layoutStyle === 'centered-glass' || loginConfig.value.layoutStyle === 'minimal-tech')
  )
)

const hasCustomSplitBg = computed(() =>
  Boolean(loginConfig.value.customStyleEnable && (loginConfig.value.backgroundUrl || loginConfig.value.backgroundColor))
)

const centeredBgStyle = computed(() => {
  if (loginConfig.value.backgroundUrl) {
    return {
      backgroundImage: `url(${loginConfig.value.backgroundUrl})`,
      backgroundSize: 'cover',
      backgroundPosition: 'center'
    }
  }
  return {
    background: loginConfig.value.backgroundColor || 'linear-gradient(135deg, #0f172a 0%, #1e293b 48%, #312e81 100%)'
  }
})

const splitLeftStyle = computed(() => {
  if (!hasCustomSplitBg.value) {
    return { backgroundColor: 'var(--el-color-primary-light-9)' }
  }
  return centeredBgStyle.value
})

const centeredCardStyle = computed(() => {
  const alpha = (loginConfig.value.cardOpacity ?? 94) / 100
  const blur = loginConfig.value.cardBlur ?? 14
  if (loginConfig.value.layoutStyle === 'minimal-tech') {
    return {
      backgroundColor: `rgba(15, 23, 42, ${alpha})`,
      backdropFilter: `blur(${blur}px)`,
      borderColor: 'rgba(255, 255, 255, 0.16)'
    }
  }
  return {
    backgroundColor: `rgba(255, 255, 255, ${alpha})`,
    backdropFilter: `blur(${blur}px)`,
    borderColor: 'rgba(255, 255, 255, 0.5)'
  }
})
</script>

<style lang="scss" scoped>
$prefix-cls: #{$namespace}-login;

.#{$prefix-cls} {
  overflow: auto;

  &__left {
    &::before {
      position: absolute;
      top: 0;
      left: 0;
      z-index: -1;
      width: 100%;
      height: 100%;
      background-image: url('@/assets/svgs/login-bg.svg');
      background-position: center;
      background-repeat: no-repeat;
      content: '';
    }
  }

  &.is-minimal-tech {
    :deep(.el-form-item__label),
    :deep(h2),
    :deep(.el-checkbox__label) {
      color: #e2e8f0;
    }
  }
}
</style>
