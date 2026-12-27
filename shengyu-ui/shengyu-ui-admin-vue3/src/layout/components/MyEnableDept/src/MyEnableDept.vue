<script lang="ts" setup>

import { getDeptId, removeDeptId, setDeptId } from '@/utils/auth'
import * as UserApi from '@/api/system/user'
import * as LoginApi from '@/api/login'
import { ElMessage } from 'element-plus'
import { usePermissionStore } from '@/store/modules/permission'
import { useTagsViewStore } from '@/store/modules/tagsView'

defineOptions({ name: 'MyEnableDept' })

const { t } = useI18n()
const activeName = ref('myEnableDept')
const list = ref<any[]>([]) // 部门列表
const redirect = ref<string>('')
const { push } = useRouter()
const permissionStore = usePermissionStore()
const tagsViewStore = useTagsViewStore()

const currentDeptId = ref<string | number | undefined>(getDeptId())

const isFocusedDept = (deptId: number) => {
  return currentDeptId.value !== undefined && currentDeptId.value !== null && String(deptId) === String(currentDeptId.value)
}

const getList = async () => {
  currentDeptId.value = getDeptId()
  list.value = await UserApi.getMyEnableDeptList()
}

// 切换或再次点击取消定位目标部门数据权限
const toDept = async (item: { deptId: number; deptName: string }) => {
  const cancelling = isFocusedDept(item.deptId)
  const targetId = cancelling ? null : item.deptId
  const res = await LoginApi.toDept(targetId)
  if (!res) {
    return
  }
  tagsViewStore.delAllViews()
  if (cancelling) {
    removeDeptId()
    currentDeptId.value = undefined
    ElMessage.success(t('layout.deptClearedToast'))
  } else {
    setDeptId(String(res.id))
    currentDeptId.value = res.id
    ElMessage.success(t('layout.deptSwitchedToast', { name: item.deptName }))
  }
  if (!redirect.value) {
    redirect.value = '/'
  }
  await push({ path: redirect.value || permissionStore.addRouters[0]?.path || '/' })
  location.reload()
}

</script>
<template>
  <div class="message">
    <ElPopover :width="400" placement="bottom" trigger="click">
      <template #reference>
        <ElBadge class="item">
          <Icon :size="18" class="cursor-pointer" icon="ri:organization-chart" @click="getList" />
        </ElBadge>
      </template>
      <ElTabs v-model="activeName">
        <ElTabPane :label="t('layout.myDept')" name="myEnableDept">
          <el-scrollbar class="message-list">
            <div v-if="!list.length" class="message-empty">
              <span class="text-sm text-[var(--el-text-color-secondary)]">{{ t('layout.noEnableDepts') }}</span>
            </div>
            <template v-for="item in list" :key="item.deptId">
              <div
                class="message-item cursor-pointer"
                :class="isFocusedDept(item.deptId) ? 'back-blue' : ''"
                @click="toDept(item)"
              >
                <div class="message-content flex w-full items-center justify-between gap-2 px-3">
                  <span class="message-title">
                    {{ item.deptName }}
                  </span>
                  <el-tag v-if="isFocusedDept(item.deptId)" size="small" type="primary" effect="light">
                    {{ t('layout.deptFocusedHint') }}
                  </el-tag>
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
    font-weight: 500;
  }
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
