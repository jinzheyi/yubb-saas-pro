<script lang="ts" setup>

import { getTenantId } from '@/utils/auth'
import { formatDate } from '@/utils/formatTime'
import * as UserApi from '@/api/system/user'
import * as LoginApi from "@/api/login";
import * as authUtil from "@/utils/auth";
import { usePermissionStore } from '@/store/modules/permission'
import {useUserStore} from "@/store/modules/user";
import {useTagsViewStore} from "@/store/modules/tagsView";

defineOptions({ name: 'MyTenant' })

const { t } = useI18n()
const activeName = ref('myTenant')
const list = ref<any[]>([]) // 租户列表
const redirect = ref<string>('')
const { push } = useRouter()
const permissionStore = usePermissionStore()
const userStore = useUserStore()
const tagsViewStore = useTagsViewStore()
const message = useMessage()

const getList = async () => {
  list.value = await UserApi.getMyTenantList()
}

const isCurrentTenant = (item: any) => String(item.id) === String(getTenantId())

// 跳转到目标租户
const toTenant = async (item: any) => {
  if (isCurrentTenant(item)) {
    message.info(t('layout.alreadyInCurrentTenant'))
    return
  }
  if (item.waitingConfirm || item.userStatus === -1) {
    try {
      await message.confirm(
        t('layout.confirmJoinEnterpriseMsg', { name: item.tenantName }),
        t('layout.confirmJoinEnterprise')
      )
    } catch {
      return
    }
  }
  const res = await LoginApi.toTenant(item.id)
  if (!res) {
    return
  }
  //退出登录的一些操作
  await userStore.loginToTenantOut()
  tagsViewStore.delAllViews()
  authUtil.setToken(res)
  if (!redirect.value) {
    redirect.value = '/'
  }
  await push({ path: redirect.value || permissionStore.addRouters[0].path })
  location.reload();
}

</script>
<template>
  <div class="message">
    <ElPopover :width="400" placement="bottom" trigger="click">
      <template #reference>
        <ElBadge class="item">
          <Icon :size="18" class="cursor-pointer" icon="ep:office-building" @click="getList" />
        </ElBadge>
      </template>
      <ElTabs v-model="activeName">
        <ElTabPane :label="t('layout.myTenant')" name="myTenant">
          <el-scrollbar class="message-list">
            <template v-for="item in list" :key="item.id">
              <div
                class="message-item"
                :class="isCurrentTenant(item) ? 'back-blue cursor-default' : 'cursor-pointer'"
                @click="toTenant(item)"
              >
                <!--                <img alt="" class="message-icon" src="@/assets/imgs/avatar.gif" />-->
                <div class="message-content w-full px-3">
                  <div class="flex items-center justify-between gap-2">
                    <span class="message-title">
                      {{ item.tenantName }}【{{ item.waitingConfirm || item.userStatus === -1 ? t('layout.waitingConfirmJoin') : (item.status === '正常' ? t('layout.statusNormal') : item.status) }}】
                    </span>
                    <el-tag v-if="isCurrentTenant(item)" size="small" type="primary" effect="light">
                      {{ t('layout.currentEnterpriseBadge') }}
                    </el-tag>
                  </div>
                  <span class="message-date">
                    {{ t('layout.lastLoginTime') }}{{ formatDate(item.loginDate) }}
                  </span>
                </div>
              </div>
            </template>
          </el-scrollbar>
        </ElTabPane>
      </ElTabs>
    </ElPopover>
  </div>
</template>
<style lang="scss" scoped>
.message-empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 260px;
  line-height: 45px;
}

.back-blue {
  background-color: var(--el-color-primary-light-9);
  border-radius: 8px;
  .message-title {
    color: var(--el-color-primary);
    font-weight: 600;
  }
}

.message-list {
  display: flex;
  height: 400px;
  flex-direction: column;

  .message-item {
    display: flex;
    align-items: center;
    padding: 14px 12px;
    border-bottom: 1px solid var(--el-border-color-light);
    cursor: pointer;
    border-radius: 8px;
    transition: background-color 0.2s ease;

    &:hover {
      background-color: var(--el-fill-color-light);
    }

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
