<template>
  <Dialog v-model="dialogVisible" :title="app?.purchased ? '插件续订' : '插件应用申请'">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="140px"
    >
      <el-form-item :label="$t('v.k0597')" prop="durationType">
        <el-radio-group v-model="formData.durationType">
          <el-radio-button
            v-for="item in durationOptions"
            :key="item.value"
            :value="item.value"
            :disabled="item.disabled"
          >
            {{ item.label }}
          </el-radio-button>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="selectedPrice != null" :label="$t('v.k0595')">
        <span class="price-text">¥{{ fenToYuan(selectedPrice) }}</span>
        <span class="price-tip">（审批通过后按所选时长生效{{ isRenewal ? '，有效期自动顺延' : '' }}）</span>
      </el-form-item>
      <el-form-item :label="$t('v.k0500')" prop="note">
        <el-input v-model="formData.note" :placeholder="$t('v.k0675')" type="textarea" />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">
        {{ isRenewal ? '提交续订' : '提交申请' }}
      </el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import * as PlugAppApi from '@/api/plug/plugApp'

defineOptions({ name: 'PlugAppBuyForm' })

const message = useMessage() // 消息弹窗
const emit = defineEmits(['success'])

const dialogVisible = ref(false) // 弹窗的是否展示
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const app = ref<PlugAppApi.PlugAppVO>() // 插件信息（含定价）

const isRenewal = computed(() => !!app.value?.purchased)

/** 订阅时长选项（随平台定价动态生成，未配置价格的档位禁用） */
const durationOptions = computed(() => [
  { value: 0, label: '半年', price: app.value?.priceHalfYear },
  { value: 1, label: '一年', price: app.value?.priceYear },
  { value: 2, label: '长期', price: app.value?.pricePermanent }
].map((item) => ({ ...item, disabled: item.price == null })))

const selectedPrice = computed(() => {
  const option = durationOptions.value.find((item) => item.value === formData.value.durationType)
  return option?.price ?? null
})

// 审核订单表单相关
const formData = ref({
  id: undefined as number | undefined,
  durationType: 1 as number | undefined,
  note: undefined as string | undefined
})
const formRules = reactive({
  durationType: [{ required: true, message: '请选择订阅时长', trigger: 'change' }]
})
const formRef = ref() // 表单 Ref

/** 分转元展示 */
const fenToYuan = (fen: number) => {
  return (fen / 100).toFixed(2)
}

const open = async (id: number) => {
  dialogVisible.value = true
  resetForm()
  // 加载插件信息（定价、已购状态）
  formLoading.value = true
  try {
    app.value = await PlugAppApi.getPlugApp(id)
    formData.value.id = id
  } finally {
    formLoading.value = false
  }
}
defineExpose({ open }) // 提供 open 方法，用于打开弹窗

/** 提交表单 */
const submitForm = async () => {
  // 校验表单
  if (!formRef) return
  const valid = await formRef.value.validate()
  if (!valid) return
  // 提交请求
  formLoading.value = true
  try {
    const data = formData.value as unknown as PlugAppApi.PlugAppBuyVO
    await PlugAppApi.plugAppBuy(data)
    message.success(isRenewal.value ? '续订申请成功，等待审核' : '申请成功，等待审核')
    dialogVisible.value = false
    emit('success')
  } finally {
    formLoading.value = false
  }
}

/** 重置表单 */
const resetForm = () => {
  formData.value = {
    id: undefined,
    durationType: 1, // 默认一年
    note: undefined
  }
  formRef.value?.resetFields()
}
</script>
<style scoped>
.price-text {
  color: var(--el-color-danger);
  font-size: 18px;
  font-weight: 600;
  margin-right: 8px;
}
.price-tip {
  color: var(--el-color-info);
  font-size: 12px;
}
</style>
