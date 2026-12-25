<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="130px"
    >
      <el-form-item :label="$t('ui.storageConfigName')" prop="name">
        <el-input v-model="formData.name" :placeholder="$t('v.k0699')" />
      </el-form-item>
      <el-form-item :label="$t('ui.remark')" prop="remark">
        <el-input v-model="formData.remark" :placeholder="$t('ui.enterRemark')" />
      </el-form-item>
      <el-form-item :label="$t('ui.storageType')" prop="storage">
        <el-select
          v-model="formData.storage"
          :disabled="formData.id !== undefined"
          :placeholder="$t('v.k0716')"
        >
          <el-option
            v-for="dict in getDictOptions(DICT_TYPE.INFRA_FILE_STORAGE)"
            :key="dict.value"
            :label="dict.label"
            :value="parseInt(dict.value)"
          />
        </el-select>
      </el-form-item>
      <!-- DB -->
      <!-- Local / FTP / SFTP -->
      <el-form-item
        v-if="formData.storage >= 10 && formData.storage <= 12"
        :label="$t('v.k0211')"
        prop="config.basePath"
      >
        <el-input v-model="formData.config.basePath" :placeholder="$t('v.k0633')" />
      </el-form-item>
      <el-form-item
        v-if="formData.storage >= 11 && formData.storage <= 12"
        :label="$t('v.k0079')"
        prop="config.host"
      >
        <el-input v-model="formData.config.host" :placeholder="$t('v.k0621')" />
      </el-form-item>
      <el-form-item
        v-if="formData.storage >= 11 && formData.storage <= 12"
        :label="$t('v.k0080')"
        prop="config.port"
      >
        <el-input-number v-model="formData.config.port" :min="0" :placeholder="$t('v.k0622')" />
      </el-form-item>
      <el-form-item
        v-if="formData.storage >= 11 && formData.storage <= 12"
        :label="$t('ui.userName')"
        prop="config.username"
      >
        <el-input v-model="formData.config.username" :placeholder="$t('ui.enterPassword')" />
      </el-form-item>
      <el-form-item
        v-if="formData.storage >= 11 && formData.storage <= 12"
        :label="$t('ui.password')"
        prop="config.password"
      >
        <el-input v-model="formData.config.password" :placeholder="$t('ui.enterPassword')" />
      </el-form-item>
      <el-form-item v-if="formData.storage === 11" :label="$t('v.k0765')" prop="config.mode">
        <el-radio-group v-model="formData.config.mode">
          <el-radio key="Active" value="Active">{{ $t('v.k0077') }}</el-radio>
          <el-radio key="Passive" value="Passive">{{ $t('v.k0588') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <!-- S3 -->
      <el-form-item v-if="formData.storage === 20" :label="$t('v.k0576')" prop="config.endpoint">
        <el-input v-model="formData.config.endpoint" :placeholder="$t('v.k0691')" />
      </el-form-item>
      <el-form-item v-if="formData.storage === 20" :label="$t('v.k0237')" prop="config.bucket">
        <el-input v-model="formData.config.bucket" :placeholder="$t('v.k0620')" />
      </el-form-item>
      <el-form-item v-if="formData.storage === 20" label="accessKey" prop="config.accessKey">
        <el-input v-model="formData.config.accessKey" :placeholder="$t('v.k0618')" />
      </el-form-item>
      <el-form-item v-if="formData.storage === 20" label="accessSecret" prop="config.accessSecret">
        <el-input v-model="formData.config.accessSecret" :placeholder="$t('v.k0619')" />
      </el-form-item>
      <el-form-item
        v-if="formData.storage === 20"
        :label="$t('v.k0404')"
        prop="config.enablePathStyleAccess"
      >
        <el-radio-group v-model="formData.config.enablePathStyleAccess">
          <el-radio key="true" :value="true">{{ $t('v.k0196') }}</el-radio>
          <el-radio key="false" :value="false">{{ $t('v.k0529') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item
        v-if="formData.storage === 20"
        :label="$t('v.k0130')"
        prop="config.enablePublicAccess"
      >
        <el-radio-group v-model="formData.config.enablePublicAccess">
          <el-radio key="true" :value="true">{{ $t('v.k0129') }}</el-radio>
          <el-radio key="false" :value="false">{{ $t('v.k0530') }}</el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item v-if="formData.storage === 20" :label="$t('v.k0157')">
        <!-- 选填，无需参数校验 -->
        <el-input v-model="formData.config.region" :placeholder="$t('v.k0606')" />
      </el-form-item>
      <!-- 通用 -->
      <el-form-item v-if="formData.storage === 20" :label="$t('v.k0573')">
        <!-- 无需参数校验，所以去掉 prop -->
        <el-input v-model="formData.config.domain" :placeholder="$t('v.k0690')" />
      </el-form-item>
      <el-form-item v-else-if="formData.storage" :label="$t('v.k0573')" prop="config.domain">
        <el-input v-model="formData.config.domain" :placeholder="$t('v.k0690')" />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">{{ $t('v.k0525') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import { DICT_TYPE, getDictOptions } from '@/utils/dict'
import * as FileConfigApi from '@/api/infra/fileConfig'
import { FormRules } from 'element-plus'

defineOptions({ name: 'InfraFileConfigForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: undefined,
  name: '',
  storage: 0,
  remark: '',
  config: {} as FileConfigApi.FileClientConfig
})
const formRules = reactive<FormRules>({
  name: [{ required: true, message: '配置名不能为空', trigger: 'blur' }],
  storage: [{ required: true, message: '存储器不能为空', trigger: 'change' }],
  config: {
    basePath: [{ required: true, message: '基础路径不能为空', trigger: 'blur' }],
    host: [{ required: true, message: '主机地址不能为空', trigger: 'blur' }],
    port: [{ required: true, message: '主机端口不能为空', trigger: 'blur' }],
    username: [{ required: true, message: '用户名不能为空', trigger: 'blur' }],
    password: [{ required: true, message: '密码不能为空', trigger: 'blur' }],
    mode: [{ required: true, message: '连接模式不能为空', trigger: 'change' }],
    endpoint: [{ required: true, message: '节点地址不能为空', trigger: 'blur' }],
    bucket: [{ required: true, message: '存储 bucket 不能为空', trigger: 'blur' }],
    accessKey: [{ required: true, message: 'accessKey 不能为空', trigger: 'blur' }],
    accessSecret: [{ required: true, message: 'accessSecret 不能为空', trigger: 'blur' }],
    enablePathStyleAccess: [
      { required: true, message: '是否 PathStyle 访问不能为空', trigger: 'change' }
    ],
    enablePublicAccess: [{ required: true, message: '公开访问设置不能为空', trigger: 'change' }],
    domain: [{ required: true, message: '自定义域名不能为空', trigger: 'blur' }]
  } as FormRules
})
const formRef = ref() // 表单 Ref

/** 打开弹窗 */
const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = t('action.' + type)
  formType.value = type
  resetForm()
  // 修改时，设置数据
  if (id) {
    formLoading.value = true
    try {
      formData.value = await FileConfigApi.getFileConfig(id)
    } finally {
      formLoading.value = false
    }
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
    const data = formData.value as unknown as FileConfigApi.FileConfigVO
    if (formType.value === 'create') {
      await FileConfigApi.createFileConfig(data)
      message.success(t('common.createSuccess'))
    } else {
      await FileConfigApi.updateFileConfig(data)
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
    name: '',
    storage: undefined!,
    remark: '',
    config: {} as FileConfigApi.FileClientConfig
  }
  formRef.value?.resetFields()
}
</script>
