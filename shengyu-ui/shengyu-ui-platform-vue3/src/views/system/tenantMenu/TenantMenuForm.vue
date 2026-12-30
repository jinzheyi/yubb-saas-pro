<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="100px"
    >
      <el-form-item :label="$t('ui.parentMenu')">
        <el-tree-select
          v-model="formData.parentId"
          :data="menuTree"
          :default-expanded-keys="[0]"
          :props="defaultProps"
          check-strictly
          node-key="id"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.menuName')" prop="name">
        <el-input v-model="formData.name" clearable :placeholder="$t('ui.enterMenuName')" />
      </el-form-item>
      <el-form-item :label="$t('v.k0581')" prop="type">
        <el-radio-group v-model="formData.type">
          <el-radio-button
            v-for="dict in getIntDictOptions(DICT_TYPE.SYSTEM_MENU_TYPE)"
            :key="dict.label"
            :value="dict.value"
          >
            {{ dict.label }}
          </el-radio-button>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="formData.type !== 3" :label="$t('ui.menuIcon')">
        <IconSelect v-model="formData.icon" clearable />
      </el-form-item>
      <el-form-item v-if="formData.type !== 3" :label="$t('ui.routePath')" prop="path">
        <template #label>
          <Tooltip
            message="访问的路由地址，如：`user`。如需外网地址时，则以 `http(s)://` 开头"
            :title="$t('ui.routePath')"
          />
        </template>
        <el-input v-model="formData.path" clearable :placeholder="$t('v.k0697')" />
      </el-form-item>
      <el-form-item v-if="formData.type === 2" :label="$t('v.k0552')" prop="component">
        <el-input v-model="formData.component" clearable :placeholder="$t('v.k0098')" />
      </el-form-item>
      <el-form-item v-if="formData.type === 2" :label="$t('v.k0551')" prop="componentName">
        <el-input v-model="formData.componentName" clearable :placeholder="$t('v.k0097')" />
      </el-form-item>
      <el-form-item v-if="formData.type !== 1" :label="$t('ui.permission')" prop="permission">
        <template #label>
          <Tooltip
            message="Controller 方法上的权限字符，如：@PreAuthorize(`@ss.hasPermission('system:user:list')`)"
            :title="$t('ui.permission')"
          />
        </template>
        <el-input v-model="formData.permission" clearable :placeholder="$t('v.k0667')" />
      </el-form-item>
      <el-form-item :label="$t('ui.displaySort')" prop="sort">
        <el-input-number v-model="formData.sort" :min="0" clearable controls-position="right" />
      </el-form-item>
      <el-form-item :label="$t('v.k0580')" prop="status">
        <el-radio-group v-model="formData.status">
          <el-radio
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.label"
            :value="dict.value"
          >
            {{ dict.label }}
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="formData.type !== 3" :label="$t('ui.visibleStatus')" prop="visible">
        <template #label>
          <Tooltip message="选择隐藏时，路由将不会出现在侧边栏，但仍然可以访问" :title="$t('ui.visibleStatus')" />
        </template>
        <el-radio-group v-model="formData.visible">
          <el-radio key="true" :value="true" border>{{ $t('v.k0414') }}</el-radio>
          <el-radio key="false" :value="false" border>{{ $t('v.k0800') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="formData.type !== 3" :label="$t('ui.alwaysShow')" prop="alwaysShow">
        <template #label>
          <Tooltip
            message="选择不是时，当该菜单只有一个子菜单时，不展示自己，直接展示子菜单"
            :title="$t('ui.alwaysShow')"
          />
        </template>
        <el-radio-group v-model="formData.alwaysShow">
          <el-radio key="true" :value="true" border>{{ $t('v.k0319') }}</el-radio>
          <el-radio key="false" :value="false" border>{{ $t('v.k0073') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="formData.type === 2" :label="$t('ui.keepAlive')" prop="keepAlive">
        <template #label>
          <Tooltip
            message="选择缓存时，则会被 `keep-alive` 缓存，必须填写「组件名称」字段"
            :title="$t('ui.keepAlive')"
          />
        </template>
        <el-radio-group v-model="formData.keepAlive">
          <el-radio key="true" :value="true" border>{{ $t('v.k0562') }}</el-radio>
          <el-radio key="false" :value="false" border>{{ $t('v.k0074') }}</el-radio>
        </el-radio-group>
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">{{ $t('v.k0525') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import { DICT_TYPE, getIntDictOptions } from '@/utils/dict'
import * as MenuApi from '@/api/system/tenantMenu'
import { CACHE_KEY, useCache } from '@/hooks/web/useCache'
import {CommonStatusEnum, MenuDimensionEnum, SystemMenuTypeEnum} from '@/utils/constants'
import { defaultProps, handleTree } from '@/utils/tree'

defineOptions({ name: 'SystemTenantMenuForm' })

const { wsCache } = useCache()
const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: 0,
  name: '',
  permission: '',
  type: SystemMenuTypeEnum.DIR,
  sort: 0,
  parentId: 0,
  path: '',
  icon: '',
  component: '',
  componentName: '',
  status: CommonStatusEnum.ENABLE,
  visible: true,
  keepAlive: true,
  alwaysShow: true,
  dimension: MenuDimensionEnum.MENU,
  plugAppSn: ''
})
const formRules = reactive({
  name: [{ required: true, message: '菜单名称不能为空', trigger: 'blur' }],
  sort: [{ required: true, message: '菜单顺序不能为空', trigger: 'blur' }],
  path: [{ required: true, message: '路由地址不能为空', trigger: 'blur' }],
  status: [{ required: true, message: '状态不能为空', trigger: 'blur' }]
})
const formRef = ref() // 表单 Ref

/** 打开弹窗 */
const open = async (type: string, id?: number, parentId?: number) => {
  dialogVisible.value = true
  dialogTitle.value = t('action.' + type)
  formType.value = type
  resetForm()
  if (parentId) {
    formData.value.parentId = parentId
  }
  formLoading.value = true
  try {
    // 修改时，设置数据
    if (id) {
      formData.value = await MenuApi.getTenantMenu(id)
    }
    // 获得菜单列表（排除自身及子孙，防止前端误选成环）
    await getTree(id)
  } catch {
    message.error('加载菜单数据失败，请重试')
  } finally {
    formLoading.value = false
  }
}
defineExpose({ open }) // 提供 open 方法，用于打开弹窗

/** 提交表单 */
const emit = defineEmits(['success']) // 定义 success 事件，用于操作成功后的回调
const submitForm = async () => {
  // 校验表单
  if (!formRef.value) return
  try {
    const valid = await formRef.value.validate()
    if (!valid) return
  } catch {
    return
  }
  // 提交请求
  formLoading.value = true
  try {
    if (
      formData.value.type === SystemMenuTypeEnum.DIR ||
      formData.value.type === SystemMenuTypeEnum.MENU
    ) {
      if (!isExternal(formData.value.path)) {
        if (formData.value.parentId === 0 && formData.value.path.charAt(0) !== '/') {
          message.error('路径必须以 / 开头')
          return
        } else if (formData.value.parentId !== 0 && formData.value.path.charAt(0) === '/') {
          message.error('路径不能以 / 开头')
          return
        }
      }
    }
    const data = formData.value as unknown as MenuApi.TenantMenuVO
    if (formType.value === 'create') {
      await MenuApi.createTenantMenu(data)
      message.success(t('common.createSuccess'))
    } else {
      await MenuApi.updateTenantMenu(data)
      message.success(t('common.updateSuccess'))
    }
    dialogVisible.value = false
    // 仅在保存成功后清理路由缓存，避免校验失败/请求异常误清缓存
    wsCache.delete(CACHE_KEY.ROLE_ROUTERS)
    // 发送操作成功的事件
    emit('success')
  } finally {
    formLoading.value = false
  }
}

/** 获取下拉框[上级菜单]的数据  */
const menuTree = ref<Tree[]>([]) // 树形结构
const getTree = async (excludeId?: number) => {
  menuTree.value = []
  const res = await MenuApi.getSimpleTenantMenusList()
  const filtered = excludeId ? excludeSubtree(res || [], excludeId) : res || []
  const menu: Tree = { id: 0, name: '主类目', children: [] }
  menu.children = handleTree(filtered)
  menuTree.value.push(menu)
}

const excludeSubtree = (list: any[], rootId: number) => {
  const blocked = new Set<number>([rootId])
  let changed = true
  while (changed) {
    changed = false
    for (const item of list) {
      if (blocked.has(item.parentId) && !blocked.has(item.id)) {
        blocked.add(item.id)
        changed = true
      }
    }
  }
  return list.filter((item) => !blocked.has(item.id))
}

/** 重置表单 */
const resetForm = () => {
  formData.value = {
    id: 0,
    name: '',
    permission: '',
    type: SystemMenuTypeEnum.DIR,
    sort: 0,
    parentId: 0,
    path: '',
    icon: '',
    component: '',
    componentName: '',
    status: CommonStatusEnum.ENABLE,
    visible: true,
    keepAlive: true,
    alwaysShow: true,
    dimension: MenuDimensionEnum.MENU,
    plugAppSn: ''
  }
  formRef.value?.resetFields()
}

/** 判断 path 是不是外部的 HTTP 等链接 */
const isExternal = (path: string) => {
  return /^(https?:|mailto:|tel:)/.test(path)
}
</script>
