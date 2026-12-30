<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle" width="50%">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-position="top"
    >
      <el-form-item :label="$t('ui.tenantName')" prop="name">
        <el-input v-model="formData.name" :placeholder="$t('ui.enterTenantName')" />
      </el-form-item>
      <el-form-item :label="$t('ui.tenantPackage')" prop="packageId">
        <el-select v-model="formData.packageId" clearable :placeholder="$t('v.k0735')">
          <el-option
            v-for="item in packageList"
            :key="item.id"
            :label="item.name"
            :value="item.id"
          />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('ui.contactName')" prop="contactName">
        <el-input v-model="formData.contactName" :placeholder="$t('ui.enterContactName')" />
      </el-form-item>
      <el-form-item :label="$t('ui.contactMobile')" prop="contactMobile">
        <el-input v-model="formData.contactMobile" maxlength="11" :placeholder="$t('ui.enterContactMobile')" />
      </el-form-item>
      <el-form-item v-if="formData.id === undefined" :label="$t('ui.emailAccount')" prop="username">
        <el-input v-model="formData.username" :placeholder="$t('v.k0698')" />
      </el-form-item>
      <el-form-item :label="$t('ui.accountQuota')" prop="accountCount">
        <el-input-number
          v-model="formData.accountCount"
          :min="1"
          controls-position="right"
          :placeholder="$t('v.k0696')"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.expireTime')" prop="expireTime">
        <el-date-picker
          v-model="formData.expireTime"
          clearable
          :placeholder="$t('v.k0741')"
          type="date"
          value-format="x"
          :default-time="defaultExpireTime"
          :disabled-date="disablePastDate"
        />
      </el-form-item>
      <el-form-item prop="website">
        <template #label>
          <span class="inline-flex items-center gap-4px">
            {{ $t('v.k0556') }}
            <el-tooltip
              :content="$t('v.k0214')"
              placement="top"
            >
              <Icon icon="ep:question-filled" class="text-[var(--el-color-info)] cursor-help" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="formData.website" :placeholder="$t('v.k0686')" />
      </el-form-item>
      <el-form-item :label="$t('ui.tenantStatus')" prop="status">
        <el-radio-group v-model="formData.status">
          <el-radio
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.value"
            :value="dict.value"
          >
            {{ dict.label }}
          </el-radio>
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
import * as TenantApi from '@/api/system/tenant'
import { CommonStatusEnum } from '@/utils/constants'
import * as TenantPackageApi from '@/api/system/tenantPackage'

defineOptions({ name: 'SystemTenantForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗
const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: undefined,
  name: undefined,
  packageId: undefined,
  contactName: undefined,
  contactMobile: undefined,
  username: undefined,
  accountCount: 10,
  expireTime: undefined,
  website: undefined,
  status: CommonStatusEnum.ENABLE
})
const formRules = reactive({
  name: [{ required: true, message: '租户名不能为空', trigger: 'blur' }],
  packageId: [{ required: true, message: '租户套餐不能为空', trigger: 'change' }],
  contactName: [{ required: true, message: '联系人不能为空', trigger: 'blur' }],
  contactMobile: [
    {
      pattern: /^1[3-9]\d{9}$/,
      message: '请输入正确的手机号码',
      trigger: 'blur'
    }
  ],
  status: [{ required: true, message: '租户状态不能为空', trigger: 'change' }],
  accountCount: [
    { required: true, message: '账号额度不能为空', trigger: 'blur' },
    { type: 'number', min: 1, message: '账号额度不能小于 1', trigger: 'blur' }
  ],
  expireTime: [{ required: true, message: '过期时间不能为空', trigger: 'change' }],
  username: [
    { required: true, message: '邮箱登录账号不能为空', trigger: ['blur', 'change'] },
    { type: 'email', message: '请输入正确的邮箱账号地址', trigger: ['blur', 'change'] }
  ]
})
const formRef = ref() // 表单 Ref
const packageList = ref([]) // 租户套餐
const defaultExpireTime = new Date(2000, 1, 1, 23, 59, 59)
const disablePastDate = (time: Date) => {
  if (formType.value !== 'create') return false
  const todayStart = new Date()
  todayStart.setHours(0, 0, 0, 0)
  return time.getTime() < todayStart.getTime()
}

/** 打开弹窗 */
const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = t('action.' + type)
  formType.value = type
  resetForm()
  formLoading.value = true
  try {
    const packages = await TenantPackageApi.getTenantPackageList()
    let currentPkgId: number | undefined
    if (id) {
      const detail = await TenantApi.getTenant(id)
      formData.value = detail
      currentPkgId = detail?.packageId
    }
    // 创建时仅展示启用套餐；编辑时保留当前已选套餐以免回显异常
    packageList.value = (packages || []).filter(
      (item) => item.status === undefined || item.status === CommonStatusEnum.ENABLE || item.id === currentPkgId
    )
  } catch {
    message.error('加载租户或套餐数据失败，请重试')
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
    const data = {
      ...formData.value,
      name: typeof formData.value.name === 'string' ? formData.value.name.trim() : formData.value.name,
      contactName:
        typeof formData.value.contactName === 'string'
          ? formData.value.contactName.trim()
          : formData.value.contactName,
      contactMobile:
        typeof formData.value.contactMobile === 'string'
          ? formData.value.contactMobile.trim()
          : formData.value.contactMobile,
      username:
        typeof formData.value.username === 'string'
          ? formData.value.username.trim().toLowerCase()
          : formData.value.username,
      website:
        typeof formData.value.website === 'string'
          ? formData.value.website.trim()
          : formData.value.website
    } as unknown as TenantApi.TenantVO
    if (formType.value === 'create') {
      await TenantApi.createTenant(data)
      message.success(t('common.createSuccess'))
    } else {
      await TenantApi.updateTenant(data)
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
    packageId: undefined,
    contactName: undefined,
    contactMobile: undefined,
    username: undefined,
    accountCount: 10,
    expireTime: undefined,
    website: undefined,
    status: CommonStatusEnum.ENABLE
  }
  formRef.value?.resetFields()
}
</script>
