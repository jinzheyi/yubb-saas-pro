<template>
  <Dialog :title="dialogTitle" v-model="dialogVisible">
    <el-form
      ref="formRef"
      :model="formData"
      :rules="formRules"
      label-width="100px"
      v-loading="formLoading"
    >
      <el-form-item label="应用名称" prop="name">
        <el-input v-model="formData.name" placeholder="请输入应用名称" />
      </el-form-item>
      <el-form-item label="概要描述" prop="outline">
        <el-input v-model="formData.outline" placeholder="请输入概要描述" type="textarea" />
      </el-form-item>
      <el-form-item label="模块条码" prop="appSn">
        <template #label>
          <Tooltip
            message="添加一个插件时需要选择模块条码，选择的内容需要开发人员定向研发才能提供选择"
            title="模块条码"
          />
        </template>
        <el-select v-model="formData.appSn" :disabled="typeof formData.id !== 'undefined'" placeholder="请选择模块条码">
          <el-option
            v-for="item in subModuleList"
            :key="item.code"
            :label="item.name"
            :value="item.code"
          />
        </el-select>
      </el-form-item>
      <el-form-item label="应用主图地址" prop="mainPic">
        <UploadImg v-model="formData.mainPic" />
      </el-form-item>
      <el-form-item label="版本号" prop="version">
        <el-input v-model="formData.version" placeholder="如 v1.0.0" class="!w-240px" />
      </el-form-item>
      <el-form-item label="分类" prop="category">
        <el-input v-model="formData.category" placeholder="如 效率工具" class="!w-240px" />
      </el-form-item>
      <el-form-item label="订阅定价" prop="priceHalfYear">
        <div class="price-row">
          <el-input-number
            v-model="formData.priceHalfYear"
            :min="0"
            :precision="2"
            :step="100"
            :controls="false"
            placeholder="不填=不提供"
            class="!w-140px"
          />
          <span class="price-unit">半年（元）</span>
          <el-input-number
            v-model="formData.priceYear"
            :min="0"
            :precision="2"
            :step="100"
            :controls="false"
            placeholder="不填=不提供"
            class="!w-140px"
          />
          <span class="price-unit">一年（元）</span>
          <el-input-number
            v-model="formData.pricePermanent"
            :min="0"
            :precision="2"
            :step="100"
            :controls="false"
            placeholder="不填=不提供"
            class="!w-140px"
          />
          <span class="price-unit">长期（元）</span>
        </div>
      </el-form-item>
      <el-form-item label="描述" prop="description">
        <Editor v-model="formData.description" height="150px" />
      </el-form-item>
      <el-form-item label="详情" prop="detail">
        <Editor v-model="formData.detail" height="200px" />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button @click="submitForm" type="primary" :disabled="formLoading">确 定</el-button>
      <el-button @click="dialogVisible = false">取 消</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import * as PlugAppApi from '@/api/plug/plugApp'

defineOptions({ name: 'PlugAppForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: undefined,
  name: undefined,
  outline: '',
  appSn: undefined,
  mainPic: undefined,
  description: '',
  version: undefined,
  category: undefined,
  detail: '',
  priceHalfYear: undefined as number | undefined, // 元，提交前转分
  priceYear: undefined as number | undefined,
  pricePermanent: undefined as number | undefined
})
const formRules = reactive({
  name: [{ required: true, message: '应用名称不能为空', trigger: 'blur' }],
  outline: [{ required: true, message: '概要描述不能为空', trigger: 'blur' }],
  appSn: [{ required: true, message: '条码不能为空', trigger: 'change' }],
  mainPic: [{ required: true, message: '应用主图地址不能为空', trigger: 'blur' }]
})
const formRef = ref() // 表单 Ref
const subModuleList = ref([]) // 模块条码列表

/** 打开弹窗 */
const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = t('action.' + type)
  formType.value = type
  resetForm()
  // 修改时，设置数据（价格分转元回显）
  if (id) {
    formLoading.value = true
    try {
      const data = await PlugAppApi.getPlugApp(id)
      formData.value = {
        ...data,
        priceHalfYear: data.priceHalfYear != null ? data.priceHalfYear / 100 : undefined,
        priceYear: data.priceYear != null ? data.priceYear / 100 : undefined,
        pricePermanent: data.pricePermanent != null ? data.pricePermanent / 100 : undefined
      } as typeof formData.value
    } finally {
      formLoading.value = false
    }
  }
  // 加载模块条码列表
  subModuleList.value = await PlugAppApi.getSubModuleList()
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
    // 价格元转分（单位：分），空值传 null = 不提供该时长
    const toFen = (v?: number) => (v == null || v === (undefined as unknown as number) ? null : Math.round(v * 100))
    const data = {
      ...formData.value,
      priceHalfYear: toFen(formData.value.priceHalfYear),
      priceYear: toFen(formData.value.priceYear),
      pricePermanent: toFen(formData.value.pricePermanent)
    } as unknown as PlugAppApi.PlugAppVO
    if (formType.value === 'create') {
      await PlugAppApi.createPlugApp(data)
      message.success(t('common.createSuccess'))
    } else {
      await PlugAppApi.updatePlugApp(data)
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
  formData.value = {
    id: undefined,
    name: undefined,
    outline: '',
    appSn: undefined,
    mainPic: undefined,
    description: '',
    version: undefined,
    category: undefined,
    detail: '',
    priceHalfYear: undefined,
    priceYear: undefined,
    pricePermanent: undefined
  }
  formRef.value?.resetFields()
}
</script>
<style scoped>
.price-row {
  display: flex;
  align-items: center;
  gap: 8px;
}
.price-unit {
  color: var(--el-color-info);
  font-size: 12px;
  margin-right: 12px;
}
</style>
