import type { App } from 'vue'
// 需要全局引入一些组件，如ElScrollbar，不然一些下拉项样式有问题
import {
  ElLoading,
  ElScrollbar,
  ElButton,
  ElTable,
  ElTableColumn,
  ElTooltip,
  ElForm,
  ElFormItem,
  ElInput,
  ElInputNumber,
  ElSelect,
  ElOption,
  ElCheckbox,
  ElCheckboxGroup,
  ElRadio,
  ElRadioGroup,
  ElSwitch,
  ElMenu,
  ElSubMenu,
  ElMenuItem,
  ElTabs,
  ElTabPane,
  ElCollapse,
  ElCollapseItem,
  ElDropdown,
  ElDropdownMenu,
  ElDropdownItem,
  ElIcon,
  ElTag,
  ElDialog,
  ElDrawer,
  ElPagination,
  ElPopover,
  ElPopconfirm
} from 'element-plus'

const plugins = [ElLoading]

const components = [
  ElScrollbar,
  ElButton,
  ElTable,
  ElTableColumn,
  ElTooltip,
  ElForm,
  ElFormItem,
  ElInput,
  ElInputNumber,
  ElSelect,
  ElOption,
  ElCheckbox,
  ElCheckboxGroup,
  ElRadio,
  ElRadioGroup,
  ElSwitch,
  ElMenu,
  ElSubMenu,
  ElMenuItem,
  ElTabs,
  ElTabPane,
  ElCollapse,
  ElCollapseItem,
  ElDropdown,
  ElDropdownMenu,
  ElDropdownItem,
  ElIcon,
  ElTag,
  ElDialog,
  ElDrawer,
  ElPagination,
  ElPopover,
  ElPopconfirm
]

export const setupElementPlus = (app: App<Element>) => {
  plugins.forEach((plugin) => {
    app.use(plugin)
  })

  components.forEach((component) => {
    if (component.name) {
      app.component(component.name, component)
    }
  })
}
