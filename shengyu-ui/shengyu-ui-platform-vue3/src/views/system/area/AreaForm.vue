<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle" width="480px">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="90px"
    >
      <el-form-item :label="$t('v.k0066')" prop="parentId">
        <el-tree-select
          v-model="formData.parentId"
          :data="parentOptions"
          :props="{ label: 'name', children: 'children' }"
          node-key="id"
          check-strictly
          :render-after-expand="false"
          :disabled="isUpdate"
          :placeholder="$t('v.k0706')"
          class="w-1/1"
        />
      </el-form-item>
      <el-form-item :label="$t('v.k0208')" prop="name">
        <el-input v-model="formData.name" :placeholder="$t('v.k0632')" maxlength="64" clearable />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">{{ $t('v.k0525') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import * as AreaApi from '@/api/system/area'

defineOptions({ name: 'SystemAreaForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中
const isUpdate = ref(false)
const formData = ref({
  id: undefined as number | undefined,
  parentId: undefined as number | undefined,
  name: ''
})
const formRules = reactive({
  parentId: [{ required: true, message: '上级地区不能为空', trigger: 'blur' }],
  name: [{ required: true, message: '地区名称不能为空', trigger: 'blur' }]
})
const formRef = ref() // 表单 Ref

/** 上级地区选项：中国根节点 + 地区树（新增时可挂在任意层级下） */
const parentOptions = ref<any[]>([])

/** 打开弹窗
 *
 * @param type create / update
 * @param areaTree 地区树（页面传入，避免重复请求）
 * @param preset 新增时的默认上级编号；修改时传整行
 */
const open = async (
  type: 'create' | 'update',
  areaTree: any[],
  preset?: { parentId?: number; id?: number; name?: string }
) => {
  dialogVisible.value = true
  dialogTitle.value = type === 'create' ? '新增地区' : '修改地区名称'
  isUpdate.value = type === 'update'
  resetForm()
  // 树顶补一个"中国"虚拟根（地区树接口返回省级及以下）
  parentOptions.value = [{ id: 1, name: '中国', type: 1, children: areaTree }]
  await nextTick()
  if (type === 'create') {
    formData.value.parentId = preset?.parentId ?? 1
  } else {
    formData.value.id = preset?.id
    formData.value.name = preset?.name ?? ''
  }
}
defineExpose({ open }) // 提供 open 方法，用于打开弹窗

/** 提交表单 */
const emit = defineEmits(['success']) // 定义 success 事件，用于操作成功后的回调
const submitForm = async () => {
  // 校验表单
  if (!formRef) return
  const valid = await formRef.value.validate()
  if (!valid) return
  // 提交请求
  formLoading.value = true
  try {
    if (isUpdate.value) {
      await AreaApi.updateArea({
        id: formData.value.id,
        name: formData.value.name
      })
      message.success(t('common.updateSuccess'))
    } else {
      await AreaApi.createArea({
        parentId: formData.value.parentId,
        name: formData.value.name
      })
      message.success(t('common.createSuccess'))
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
  formData.value = {
    id: undefined,
    parentId: undefined,
    name: ''
  }
  formRef.value?.resetFields()
}
</script>
