<template>
  <el-row v-show="getShow" style="margin-right: -10px; margin-left: -10px">
    <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
      <LoginFormTitle style="width: 100%" />
    </el-col>
    <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
      <el-card v-loading="qrLoading" class="mb-10px text-center" shadow="hover">
        <div class="relative inline-block">
          <Qrcode :text="qrContent || 'loading'" :logo="logoImg" />
          <div
            v-if="qrStatus === 'SCANNED'"
            class="absolute inset-0 flex flex-col items-center justify-center bg-white/90 rounded"
          >
            <el-avatar v-if="scannedAvatar" :size="48" :src="scannedAvatar" class="mb-8px" />
            <Icon v-else icon="ep:circle-check-filled" :size="44" class="mb-8px text-green-500" />
            <div class="text-14px font-600">
              {{ scannedNickname ? `${scannedNickname} ${t('login.qrScanned')}` : t('login.qrScanned') }}
            </div>
            <div class="mt-4px text-12px text-gray-500">{{ t('login.qrConfirmOnApp') }}</div>
          </div>
          <div
            v-else-if="qrStatus === 'EXPIRED' || qrStatus === 'CANCELLED'"
            class="absolute inset-0 flex flex-col items-center justify-center bg-white/92 rounded cursor-pointer"
            @click="initQrCode()"
          >
            <Icon icon="ep:refresh-right" :size="40" class="mb-8px text-gray-600" />
            <div class="text-14px font-600">
              {{ qrStatus === 'CANCELLED' ? t('login.qrCancelled') : t('login.qrExpired') }}
            </div>
            <el-button class="mt-8px" type="primary" size="small">{{ t('login.qrRefresh') }}</el-button>
          </div>
        </div>
      </el-card>
    </el-col>
    <el-divider class="enter-x">{{ t('login.qrScanTip') }}</el-divider>
    <el-col :span="24" style="padding-right: 10px; padding-left: 10px">
      <div class="mt-15px w-[100%]">
        <XButton :title="t('login.backLogin')" class="w-[100%]" @click="handleBackLogin()" />
      </div>
    </el-col>
  </el-row>
</template>
<script lang="ts" setup>
import logoImg from '@/assets/imgs/logo.png'
import * as LoginApi from '@/api/login'
import * as authUtil from '@/utils/auth'
import { usePermissionStore } from '@/store/modules/permission'
import { useUserStore } from '@/store/modules/user'
import { useDictStore } from '@/store/modules/dict'
import LoginFormTitle from './LoginFormTitle.vue'
import { LoginStateEnum, useLoginState } from './useLogin'

defineOptions({ name: 'QrCodeForm' })

const { t } = useI18n()
const message = useMessage()
const { push, currentRoute } = useRouter()
const permissionStore = usePermissionStore()
const userStore = useUserStore()
const dictStore = useDictStore()
const { handleBackLogin, getLoginState } = useLoginState()
const getShow = computed(() => unref(getLoginState) === LoginStateEnum.QR_CODE)

const qrLoading = ref(false)
const qrId = ref('')
const qrSecret = ref('')
const qrContent = ref('')
const qrStatus = ref<'PENDING' | 'SCANNED' | 'CONFIRMED' | 'CANCELLED' | 'EXPIRED'>('PENDING')
const scannedNickname = ref('')
const scannedAvatar = ref('')
let pollTimer: ReturnType<typeof setInterval> | null = null

const stopPolling = () => {
  if (pollTimer) {
    clearInterval(pollTimer)
    pollTimer = null
  }
}

const initQrCode = async () => {
  stopPolling()
  qrLoading.value = true
  qrStatus.value = 'PENDING'
  scannedNickname.value = ''
  scannedAvatar.value = ''
  try {
    const res = await LoginApi.generateQrCode()
    qrId.value = res.qrId
    qrSecret.value = res.qrSecret
    qrContent.value = res.qrContent
    pollTimer = setInterval(checkQrStatus, 2000)
  } finally {
    qrLoading.value = false
  }
}

const checkQrStatus = async () => {
  if (!getShow.value || !qrId.value || !qrSecret.value) {
    return
  }
  try {
    const res = await LoginApi.pollQrCode(qrId.value, qrSecret.value)
    qrStatus.value = res.status
    if (res.status === 'SCANNED') {
      scannedNickname.value = res.nickname || ''
      scannedAvatar.value = res.avatar || ''
    } else if (res.status === 'CONFIRMED' && res.ticket) {
      stopPolling()
      const tokenRes = await LoginApi.exchangeQrLogin({
        qrId: qrId.value,
        qrSecret: qrSecret.value,
        ticket: res.ticket
      })
      authUtil.setToken(tokenRes)
      await Promise.all([userStore.setUserInfoAction(), dictStore.setDictMap()])
      const redirect = (currentRoute.value.query?.redirect as string) || '/'
      push({ path: redirect || permissionStore.addRouters[0]?.path || '/' })
    } else if (res.status === 'EXPIRED' || res.status === 'CANCELLED') {
      stopPolling()
    }
  } catch (err: any) {
    stopPolling()
    message.error(err?.message || '扫码状态查询失败，请刷新重试')
    qrStatus.value = 'EXPIRED'
  }
}

watch(getShow, (visible) => {
  if (visible) {
    initQrCode()
  } else {
    stopPolling()
  }
})

onBeforeUnmount(() => {
  stopPolling()
})
</script>
