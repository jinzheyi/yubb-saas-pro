<script lang="ts" setup>
import { useAppStore } from '@/store/modules/app'
import { useDesign } from '@/hooks/web/useDesign'
import { Sunny, Moon } from '@element-plus/icons-vue'

defineOptions({ name: 'ThemeSwitch' })

const { getPrefixCls } = useDesign()
const prefixCls = getPrefixCls('theme-switch')
const appStore = useAppStore()

// 与 appStore.isDark 双向同步（设置抽屉、登录页、顶栏任意一处切换均实时联动）
const isDark = computed({
  get: () => appStore.getIsDark,
  set: (val: boolean) => appStore.setIsDark(val)
})
</script>

<template>
  <ElSwitch
    v-model="isDark"
    :active-action-icon="Moon"
    :inactive-action-icon="Sunny"
    :class="prefixCls"
    class="theme-mode-switch"
  />
</template>

<style lang="scss" scoped>
.theme-mode-switch {
  --el-switch-on-color: #1e293b;
  --el-switch-off-color: #e2e8f0;
  --el-switch-border-color: #cbd5e1;

  :deep(.el-switch__core) {
    height: 24px;
    min-width: 46px;
    border-radius: 999px;
  }

  :deep(.el-switch__action) {
    width: 18px;
    height: 18px;
    background-color: #ffffff;
    color: #f59e0b;
    box-shadow: 0 1px 3px rgb(15 23 42 / 20%);
  }

  &.is-checked {
    --el-switch-border-color: #334155;

    :deep(.el-switch__action) {
      background-color: #0f172a;
      color: #fde047;
    }
  }
}
</style>
