<script lang="ts" setup>
import { formatDate } from '@/utils/formatTime'
import * as NotifyMessageApi from '@/api/system/notify/message'
import { useUserStoreWithOut } from '@/store/modules/user'
import { propTypes } from '@/utils/propTypes'
import {
  NettyMessageType,
  connectNettySocket,
  disconnectNettySocket,
  subscribeNettySocket
} from '@/utils/nettySocket'

defineOptions({ name: 'Message' })

defineProps({
  color: propTypes.string.def('')
})

const { t } = useI18n()
const { push } = useRouter()
const userStore = useUserStoreWithOut()
const activeName = ref('notice')
const unreadCount = ref(0) // 未读消息数量
const list = ref<any[]>([]) // 消息列表

// 获得消息列表
const getList = async () => {
  list.value = await NotifyMessageApi.getUnreadNotifyMessageList()
  // 强制设置 unreadCount 为 0，避免小红点因为轮询太慢，不消除
  unreadCount.value = 0
}

// 获得未读消息数
const getUnreadCount = async () => {
  if (!userStore.getIsSetUser) {
    unreadCount.value = 0
    return
  }
  const data = await NotifyMessageApi.getUnreadNotifyMessageCount()
  unreadCount.value = data
}

// 跳转我的站内信
const goMyList = () => {
  push({
    name: 'MyNotifyMessage'
  })
}

let unsubscribeNetty: (() => void) | null = null
let refreshDebounceTimer: ReturnType<typeof setTimeout> | null = null

const scheduleUnreadRefresh = () => {
  if (refreshDebounceTimer) {
    clearTimeout(refreshDebounceTimer)
  }
  refreshDebounceTimer = setTimeout(() => {
    refreshDebounceTimer = null
    getUnreadCount()
  }, 300)
}

// ========== 初始化 =========
onMounted(() => {
  // 首次加载小红点
  getUnreadCount()

  // 订阅 Netty 实时推送，替代低效的 2 分钟 HTTP 轮询
  unsubscribeNetty = subscribeNettySocket((event) => {
    if (event.type === 'connected') {
      getUnreadCount()
      return
    }
    if (
      event.type === 'message' &&
      (event.messageType === NettyMessageType.SYSTEM_NOTIFY ||
        event.messageType === NettyMessageType.BADGE_UPDATE)
    ) {
      scheduleUnreadRefresh()
    }
  })

  if (userStore.getIsSetUser) {
    connectNettySocket()
  }
})

watch(
  () => userStore.getIsSetUser,
  (loggedIn) => {
    if (loggedIn) {
      getUnreadCount()
      connectNettySocket()
    } else {
      unreadCount.value = 0
      disconnectNettySocket()
    }
  }
)

onBeforeUnmount(() => {
  if (refreshDebounceTimer) {
    clearTimeout(refreshDebounceTimer)
    refreshDebounceTimer = null
  }
  if (unsubscribeNetty) {
    unsubscribeNetty()
    unsubscribeNetty = null
  }
  disconnectNettySocket()
})
</script>
<template>
  <div class="message">
    <ElPopover :width="400" placement="bottom" trigger="click">
      <template #reference>
        <span class="message-trigger cursor-pointer" @click="getList">
          <ElBadge :is-dot="unreadCount > 0" class="item">
            <Icon :size="18" icon="ep:bell" :color="color" />
          </ElBadge>
        </span>
      </template>
      <ElTabs v-model="activeName">
        <ElTabPane :label="t('layout.myInbox')" name="notice">
          <el-scrollbar class="message-list">
            <template v-for="item in list" :key="item.id">
              <div class="message-item">
                <img alt="" class="message-icon" src="@/assets/imgs/avatar.gif" />
                <div class="message-content">
                  <span class="message-title">
                    {{ item.templateNickname }}：{{ item.templateContent }}
                  </span>
                  <span class="message-date">
                    {{ formatDate(item.createTime) }}
                  </span>
                </div>
              </div>
            </template>
          </el-scrollbar>
        </ElTabPane>
      </ElTabs>
      <!-- 更多 -->
      <div style="margin-top: 10px; text-align: right">
        <XButton preIcon="ep:view" :title="t('home.viewAll')" type="primary" @click="goMyList" />
      </div>
    </ElPopover>
  </div>
</template>
<style lang="scss" scoped>
.message {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  line-height: 1;

  .message-trigger {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    height: 100%;
  }

  :deep(.el-badge) {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    height: auto !important;
    line-height: 1;
    vertical-align: middle;
  }

  :deep(.el-badge__content.is-dot) {
    top: 2px;
    right: 2px;
  }
}

.message-empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 260px;
  line-height: 45px;
}

.message-list {
  display: flex;
  height: 400px;
  flex-direction: column;

  .message-item {
    display: flex;
    align-items: center;
    padding: 20px 0;
    border-bottom: 1px solid var(--el-border-color-light);

    &:last-child {
      border: none;
    }

    .message-icon {
      width: 40px;
      height: 40px;
      margin: 0 20px 0 5px;
    }

    .message-content {
      display: flex;
      flex-direction: column;

      .message-title {
        margin-bottom: 5px;
      }

      .message-date {
        font-size: 12px;
        color: var(--el-text-color-secondary);
      }
    }
  }
}
</style>
