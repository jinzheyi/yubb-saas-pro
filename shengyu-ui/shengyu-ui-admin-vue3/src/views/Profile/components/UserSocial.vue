<template>
  <el-table :data="socialUsers" :show-header="false">
    <el-table-column fixed="left" :title="$t('v.k0288')" type="seq" width="60" />
    <el-table-column align="left" :label="$t('ui.socialPlatform')" width="160">
      <template #default="{ row }">
        <div class="flex items-center gap-2">
          <img :src="row.img" alt="" class="h-5 w-5 shrink-0 align-middle" />
          <span>{{ getSocialTitle(row) }}</span>
        </div>
      </template>
    </el-table-column>
    <el-table-column align="center" :label="$t('ui.actions')">
      <template #default="{ row }">
        <template v-if="row.openid">
          {{ $t('v.k0276') }}
          <XTextButton class="mr-5" :title="$t('v.k0002')" type="primary" @click="unbind(row)" />
        </template>
        <template v-else>
          {{ $t('v.k0440') }}
          <XTextButton class="mr-5" :title="$t('v.k0001')" type="primary" @click="bind(row)" />
        </template>
      </template>
    </el-table-column>
  </el-table>
</template>
<script lang="ts" setup>
import { SystemUserSocialTypeEnum } from '@/utils/constants'
import { getUserProfile, ProfileVO } from '@/api/system/user/profile'
import { socialAuthRedirect, socialBind, socialUnbind } from '@/api/system/user/socialUser'

defineOptions({ name: 'UserSocial' })
defineProps<{
  activeName: string
}>()
const { t } = useI18n()
const { locale } = useI18n() as any
const getSocialTitle = (row: any) => {
  if (locale.value === 'en') {
    if (row.source === 'dingtalk') return 'DingTalk'
    if (row.source === 'wechat_enterprise') return 'WeCom'
  }
  return row.title
}
const message = useMessage()
const socialUsers = ref<any[]>([])
const userInfo = ref<ProfileVO>()

const initSocial = async () => {
  socialUsers.value = [] // 重置避免无限增长
  const res = await getUserProfile()
  userInfo.value = res
  for (const i in SystemUserSocialTypeEnum) {
    const socialUser = { ...SystemUserSocialTypeEnum[i] }
    socialUsers.value.push(socialUser)
    if (userInfo.value?.socialUsers) {
      for (const j in userInfo.value.socialUsers) {
        if (socialUser.type === userInfo.value.socialUsers[j].type) {
          socialUser.openid = userInfo.value.socialUsers[j].openid
          break
        }
      }
    }
  }
}
const route = useRoute()
const emit = defineEmits<{
  (e: 'update:activeName', v: string): void
}>()
const bindSocial = () => {
  // 社交绑定
  const type = getUrlValue('type')
  const code = route.query.code
  const state = route.query.state
  if (!code) {
    return
  }
  socialBind(type, code, state).then(async () => {
    message.success(t('common.updateSuccess'))
    emit('update:activeName', 'userSocial')
    await initSocial()
    router.replace({ path: route.path })
  })
}

// 双层 encode 需要在回调后进行 decode
function getUrlValue(key: string): string {
  const url = new URL(decodeURIComponent(location.href))
  return url.searchParams.get(key) ?? ''
}

const bind = (row) => {
  // 双层 encode 解决钉钉回调 type 参数丢失的问题
  const redirectUri = location.origin + '/user/profile?' + encodeURIComponent(`type=${row.type}`)
  // 进行跳转
  socialAuthRedirect(row.type, encodeURIComponent(redirectUri)).then((res) => {
    window.location.href = res
  })
}
const unbind = async (row) => {
  const res = await socialUnbind(row.type, row.openid)
  if (res) {
    row.openid = undefined
  }
  message.success(t('common.delSuccess'))
}

onMounted(async () => {
  await initSocial()
})

const router = useRouter()
watch(
  () => route.query,
  () => {
    bindSocial()
  },
  {
    immediate: true
  }
)
</script>
