<script lang="tsx">
import { defineComponent, computed } from 'vue'
import { useI18n } from '@/hooks/web/useI18n'
import { Message } from '@/layout/components//Message'
import { PlugApp } from '@/layout/components//PlugApp'
import QuickLaunchModal from '@/views/bpm/approve/launch/QuickLaunchModal.vue'
import { Plus, CirclePlus } from '@element-plus/icons-vue'
import { MyTenant } from '@/layout/components//MyTenant'
import { MyEnableDept } from '@/layout/components//MyEnableDept'
import { Collapse } from '@/layout/components/Collapse'
import { UserInfo } from '@/layout/components/UserInfo'
import { Screenfull } from '@/layout/components/Screenfull'
import { Breadcrumb } from '@/layout/components/Breadcrumb'
import { SizeDropdown } from '@/layout/components/SizeDropdown'
import { LocaleDropdown } from '@/layout/components/LocaleDropdown'
import RouterSearch from '@/components/RouterSearch/index.vue'
import { useAppStore } from '@/store/modules/app'
import { useDesign } from '@/hooks/web/useDesign'

const { getPrefixCls, variables } = useDesign()

const prefixCls = getPrefixCls('tool-header')

const appStore = useAppStore()

// 面包屑
const breadcrumb = computed(() => appStore.getBreadcrumb)

// 折叠图标
const hamburger = computed(() => appStore.getHamburger)

// 全屏图标
const screenfull = computed(() => appStore.getScreenfull)

// 搜索图片
const search = computed(() => appStore.search)

// 尺寸图标
const size = computed(() => appStore.getSize)

// 布局
const layout = computed(() => appStore.getLayout)

// 多语言图标
const locale = computed(() => appStore.getLocale)

// 消息图标
const message = computed(() => appStore.getMessage)

// 应用市场图标
const plugApp = computed(() => appStore.getPlugApp)

// 我的租户图标
const myTenant = computed(() => appStore.getMyTenant)

// 我的启用部门图标
const myEnableDept = computed(() => appStore.getMyEnableDept)
const quickLaunchVisible = ref(false)

export default defineComponent({
  name: 'ToolHeader',
  setup() {
    const { t } = useI18n()
    return () => (
      <div
        id={`${variables.namespace}-tool-header`}
        class={[
          prefixCls,
          'h-[var(--top-tool-height)] relative px-[var(--top-tool-p-x)] flex items-center justify-between',
          'dark:bg-[var(--el-bg-color)]'
        ]}
      >
        {layout.value !== 'top' ? (
          <div class="h-full flex items-center tool-header-actions">
            {hamburger.value && layout.value !== 'cutMenu' ? (
              <Collapse class="custom-hover" color="var(--top-header-text-color)"></Collapse>
            ) : undefined}
            {breadcrumb.value ? <Breadcrumb class="lt-md:hidden"></Breadcrumb> : undefined}
          </div>
        ) : undefined}
        <div class="h-full flex items-center tool-header-actions">
          <el-tooltip content={t('layout.quickStartBpm')} placement="bottom">
            <div
              class="custom-hover flex h-full cursor-pointer items-center px-[10px]"
              onClick={() => (quickLaunchVisible.value = true)}
            >
              <ElIcon size={18} color="var(--top-header-text-color)">
                <CirclePlus />
              </ElIcon>
            </div>
          </el-tooltip>
          {screenfull.value ? (
            <Screenfull class="custom-hover" color="var(--top-header-text-color)"></Screenfull>
          ) : undefined}
          {search.value ? <RouterSearch isModal={false} color="var(--top-header-text-color)"/> : undefined}
          {size.value ? (
            <SizeDropdown class="custom-hover" color="var(--top-header-text-color)"></SizeDropdown>
          ) : undefined}
          {locale.value ? (
            <LocaleDropdown
              class="custom-hover"
              color="var(--top-header-text-color)"
            ></LocaleDropdown>
          ) : undefined}
          {message.value ? (
            <Message class="custom-hover" color="var(--top-header-text-color)"></Message>
          ) : undefined}
          {plugApp.value ? (
            <PlugApp class="custom-hover" color="var(--top-header-text-color)"></PlugApp>
          ) : undefined}
          {myEnableDept.value ? (
            <MyEnableDept class="custom-hover" color="var(--top-header-text-color)"></MyEnableDept>
          ) : undefined}
          {myTenant.value ? (
            <MyTenant class="custom-hover" color="var(--top-header-text-color)"></MyTenant>
          ) : undefined}
          <UserInfo></UserInfo>
        </div>
        <QuickLaunchModal v-model={quickLaunchVisible.value} />
      </div>
    )
  }
})
</script>

<style lang="scss" scoped>
$prefix-cls: #{$namespace}-tool-header;

.#{$prefix-cls} {
  transition: left var(--transition-time-02);

  :deep(.tool-header-actions) {
    > .custom-hover,
    > .message {
      display: inline-flex !important;
      align-items: center !important;
      height: 100% !important;
    }

    .el-tooltip__trigger,
    .el-dropdown {
      display: inline-flex !important;
      align-items: center !important;
      height: 100% !important;
    }

    .el-badge {
      display: inline-flex !important;
      align-items: center !important;
      height: auto !important;
      line-height: 1 !important;
    }

    .el-icon,
    .v-icon {
      display: inline-flex !important;
      align-items: center !important;
      justify-content: center !important;
      vertical-align: middle !important;
    }
  }
}
</style>
