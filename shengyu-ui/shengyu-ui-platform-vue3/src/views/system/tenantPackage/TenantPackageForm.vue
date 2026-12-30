<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="80px"
    >
      <el-form-item :label="$t('v.k0222')" prop="name">
        <el-input v-model="formData.name" :placeholder="$t('v.k0635')" />
      </el-form-item>
      <el-form-item :label="$t('ui.menuPermission')" prop="menuIds">
        <el-card class="cardHeight">
          <template #header>
            {{ $t('v.k0124') }}
            <el-switch
              v-model="treeNodeAll"
              :active-text="$t('v.k0403')"
              :inactive-text="$t('v.k0195')"
              inline-prompt
              @change="handleCheckedTreeNodeAll"
            />
            {{ $t('v.k0125') }}
            <el-switch
              v-model="menuExpand"
              :active-text="$t('v.k0265')"
              :inactive-text="$t('v.k0341')"
              inline-prompt
              @change="handleCheckedTreeExpand"
            />
          </template>
          <el-tree
            ref="treeRef"
            :data="menuOptions"
            :props="defaultProps"
            :empty-text="$t('v.k0152')"
            node-key="id"
            show-checkbox
          />
        </el-card>
      </el-form-item>
      <el-form-item :label="$t('ui.status')" prop="status">
        <el-radio-group v-model="formData.status">
          <el-radio
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.value"
            :value="parseInt(dict.value)"
          >
            {{ dict.label }}
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item :label="$t('ui.remark')" prop="remark">
        <el-input v-model="formData.remark" :placeholder="$t('ui.enterRemark')" />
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
import { CommonStatusEnum } from '@/utils/constants'
import { defaultProps, handleTree } from '@/utils/tree'
import * as TenantPackageApi from '@/api/system/tenantPackage'
import * as MenuApi from '@/api/system/tenantMenu'
import { ElTree } from 'element-plus'

defineOptions({ name: 'SystemTenantPackageForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: null,
  name: null,
  remark: null,
  menuIds: [],
  status: CommonStatusEnum.ENABLE
})
const formRules = reactive({
  name: [{ required: true, message: '套餐名不能为空', trigger: 'blur' }],
  status: [{ required: true, message: '状态不能为空', trigger: 'blur' }],
  menuIds: [{ required: true, message: '关联的菜单编号不能为空', trigger: 'blur' }]
})
const formRef = ref() // 表单 Ref
const menuOptions = ref<any[]>([]) // 树形结构数据
const menuExpand = ref(false) // 展开/折叠
const treeRef = ref<InstanceType<typeof ElTree>>() // 树组件 Ref
const treeNodeAll = ref(false) // 全选/全不选

/** 打开弹窗 */
const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = t('action.' + type)
  formType.value = type
  resetForm()
  formLoading.value = true
  try {
    // 加载 Menu 列表。注意，必须放在前面，不然下面 setChecked 没数据节点
    menuOptions.value = handleTree(await MenuApi.getSimpleTenantMenusList())
    // 修改时，设置数据
    if (id) {
      const res = await TenantPackageApi.getTenantPackage(id)
      formData.value = {
        ...res,
        menuIds: Array.isArray(res?.menuIds) ? res.menuIds : []
      }
      await nextTick()
      formData.value.menuIds.forEach((menuId: number) => {
        treeRef.value?.setChecked(menuId, true, false)
      })
    }
  } catch {
    message.error('加载套餐或菜单数据失败，请重试')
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
  const checkedKeys = (treeRef.value?.getCheckedKeys(false) || []) as Array<number>
  const halfCheckedKeys = (treeRef.value?.getHalfCheckedKeys() || []) as Array<number>
  formData.value.menuIds = Array.from(new Set([...checkedKeys, ...halfCheckedKeys]))
  try {
    const valid = await formRef.value.validate()
    if (!valid) return
  } catch {
    return
  }
  // 提交请求
  formLoading.value = true
  try {
    const data = {
      ...formData.value,
      name: typeof formData.value.name === 'string' ? formData.value.name.trim() : formData.value.name
    } as unknown as TenantPackageApi.TenantPackageVO
    if (formType.value === 'create') {
      await TenantPackageApi.createTenantPackage(data)
      message.success(t('common.createSuccess'))
    } else {
      await TenantPackageApi.updateTenantPackage(data)
      message.success(t('common.updateSuccess'))
    }
    dialogVisible.value = false
    // 发送操作成功的事件
    emit('success')
  } finally {
    formLoading.value = false
  }
}

/** 重置表单 */
const resetForm = () => {
  // 重置选项
  treeNodeAll.value = false
  menuExpand.value = false
  // 重置表单
  formData.value = {
    id: null,
    name: null,
    remark: null,
    menuIds: [],
    status: CommonStatusEnum.ENABLE
  }
  treeRef.value?.setCheckedNodes([])
  formRef.value?.resetFields()
}

/** 全选/全不选 */
const handleCheckedTreeNodeAll = () => {
  treeRef.value.setCheckedNodes(treeNodeAll.value ? menuOptions.value : [])
}

/** 展开/折叠全部 */
const handleCheckedTreeExpand = () => {
  const nodes = treeRef.value?.store.nodesMap
  for (let node in nodes) {
    if (nodes[node].expanded === menuExpand.value) {
      continue
    }
    nodes[node].expanded = menuExpand.value
  }
}
</script>
<style lang="scss" scoped>
.cardHeight {
  width: 100%;
  max-height: 400px;
  overflow-y: scroll;
}
</style>
