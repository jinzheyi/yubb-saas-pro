<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle" max-height="500px" scroll>
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="160px"
    >
      <el-form-item prop="clientId">
        <template #label>
          <span>
            {{ $t('v.k0252') }}
            <el-tooltip
              :content="$t('v.k0543')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="formData.clientId" :placeholder="$t('v.k0642')" />
      </el-form-item>
      <el-form-item prop="secret">
        <template #label>
          <span>
            {{ $t('v.k0250') }}
            <el-tooltip
              :content="$t('v.k0490')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="formData.secret" :placeholder="$t('v.k0640')" />
      </el-form-item>
      <el-form-item :label="$t('ui.appName')" prop="name">
        <el-input v-model="formData.name" :placeholder="$t('ui.enterAppName')" />
      </el-form-item>
      <el-form-item :label="$t('v.k0295')">
        <UploadImg v-model="formData.logo" :limit="1" />
      </el-form-item>
      <el-form-item :label="$t('v.k0297')">
        <el-input v-model="formData.description" :placeholder="$t('ui.enterAppName')" type="textarea" />
      </el-form-item>
      <el-form-item :label="$t('ui.status')" prop="status">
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
      <el-form-item prop="accessTokenValiditySeconds">
        <template #label>
          <span>
            {{ $t('v.k0602') }}
            <el-tooltip
              :content="$t('v.k0052')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input-number v-model="formData.accessTokenValiditySeconds" :placeholder="$t('v.k0159')" />
      </el-form-item>
      <el-form-item prop="refreshTokenValiditySeconds">
        <template #label>
          <span>
            {{ $t('v.k0149') }}
            <el-tooltip
              :content="$t('v.k0053')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input-number v-model="formData.refreshTokenValiditySeconds" :placeholder="$t('v.k0160')" />
      </el-form-item>
      <el-form-item prop="authorizedGrantTypes">
        <template #label>
          <span>
            {{ $t('v.k0346') }}
            <el-tooltip
              :content="$t('v.k0117')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.authorizedGrantTypes"
          filterable
          multiple
          :placeholder="$t('v.k0720')"
          style="width: 500px"
        >
          <el-option
            v-for="dict in getDictOptions(DICT_TYPE.SYSTEM_OAUTH2_GRANT_TYPE)"
            :key="dict.value"
            :label="dict.label"
            :value="dict.value"
          />
        </el-select>
      </el-form-item>
      <el-form-item prop="scopes">
        <template #label>
          <span>
            {{ $t('v.k0347') }}
            <el-tooltip
              :content="$t('v.k0542')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.scopes"
          filterable
          multiple
          allow-create
          :placeholder="$t('v.k0655')"
          style="width: 500px"
        >
          <el-option v-for="scope in formData.scopes" :key="scope" :label="scope" :value="scope" />
        </el-select>
      </el-form-item>
      <el-form-item prop="autoApproveScopes">
        <template #label>
          <span>
            {{ $t('v.k0569') }}
            <el-tooltip
              :content="$t('v.k0154')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.autoApproveScopes"
          filterable
          multiple
          :placeholder="$t('v.k0738')"
          style="width: 500px"
        >
          <el-option v-for="scope in formData.scopes" :key="scope" :label="scope" :value="scope" />
        </el-select>
      </el-form-item>
      <el-form-item prop="redirectUris">
        <template #label>
          <span>
            {{ $t('v.k0188') }}
            <el-tooltip
              :content="$t('v.k0345')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.redirectUris"
          allow-create
          filterable
          multiple
          :placeholder="$t('v.k0631')"
          style="width: 500px"
        >
          <el-option
            v-for="redirectUri in formData.redirectUris"
            :key="redirectUri"
            :label="redirectUri"
            :value="redirectUri"
          />
        </el-select>
      </el-form-item>
      <el-form-item prop="authorities">
        <template #label>
          <span>
            {{ $t('v.k0445') }}
            <el-tooltip
              :content="$t('v.k0804')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.authorities"
          allow-create
          filterable
          multiple
          :placeholder="$t('v.k0179')"
          style="width: 500px"
        >
          <el-option
            v-for="authority in formData.authorities"
            :key="authority"
            :label="authority"
            :value="authority"
          />
        </el-select>
      </el-form-item>
      <el-form-item prop="resourceIds">
        <template #label>
          <span>
            {{ $t('v.k0748') }}
            <el-tooltip
              :content="$t('v.k0805')"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-select
          v-model="formData.resourceIds"
          allow-create
          filterable
          multiple
          :placeholder="$t('v.k0180')"
          style="width: 500px"
        >
          <el-option
            v-for="resourceId in formData.resourceIds"
            :key="resourceId"
            :label="resourceId"
            :value="resourceId"
          />
        </el-select>
      </el-form-item>
      <el-form-item prop="additionalInformation">
        <template #label>
          <span>
            {{ $t('v.k0798') }}
            <el-tooltip
              content='扩展 JSON 元数据（可选），需为合法 JSON 字符串，示例：{"systemCode":"ERP"}'
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input
          v-model="formData.additionalInformation"
          placeholder='请输入 JSON 格式附加信息，示例：{"systemCode":"ERP"}'
          type="textarea"
        />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">{{ $t('v.k0525') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import { DICT_TYPE, getDictOptions, getIntDictOptions } from '@/utils/dict'
import { CommonStatusEnum } from '@/utils/constants'
import * as ClientApi from '@/api/system/oauth2/client'

defineOptions({ name: 'SystemOAuth2ClientForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  id: undefined,
  clientId: undefined,
  secret: undefined,
  name: undefined,
  logo: undefined,
  description: undefined,
  status: CommonStatusEnum.ENABLE,
  accessTokenValiditySeconds: 30 * 60,
  refreshTokenValiditySeconds: 30 * 24 * 60 * 60,
  redirectUris: [],
  authorizedGrantTypes: [],
  scopes: [],
  autoApproveScopes: [],
  authorities: [],
  resourceIds: [],
  additionalInformation: undefined
})
const formRules = reactive({
  clientId: [{ required: true, message: '客户端编号不能为空', trigger: 'blur' }],
  secret: [{ required: true, message: '客户端密钥不能为空', trigger: 'blur' }],
  name: [{ required: true, message: '应用名不能为空', trigger: 'blur' }],
  logo: [{ required: true, message: '应用图标不能为空', trigger: 'blur' }],
  status: [{ required: true, message: '状态不能为空', trigger: 'blur' }],
  accessTokenValiditySeconds: [
    { required: true, message: '访问令牌的有效期不能为空', trigger: 'blur' }
  ],
  refreshTokenValiditySeconds: [
    { required: true, message: '刷新令牌的有效期不能为空', trigger: 'blur' }
  ],
  redirectUris: [{ required: true, message: '可重定向的 URI 地址不能为空', trigger: 'blur' }],
  authorizedGrantTypes: [{ required: true, message: '授权类型不能为空', trigger: 'blur' }]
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
      formData.value = await ClientApi.getOAuth2Client(id)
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
    const data = formData.value as unknown as ClientApi.OAuth2ClientVO
    if (formType.value === 'create') {
      await ClientApi.createOAuth2Client(data)
      message.success(t('common.createSuccess'))
    } else {
      await ClientApi.updateOAuth2Client(data)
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
    clientId: undefined,
    secret: undefined,
    name: undefined,
    logo: undefined,
    description: undefined,
    status: CommonStatusEnum.ENABLE,
    accessTokenValiditySeconds: 30 * 60,
    refreshTokenValiditySeconds: 30 * 24 * 60 * 60,
    redirectUris: [],
    authorizedGrantTypes: [],
    scopes: [],
    autoApproveScopes: [],
    authorities: [],
    resourceIds: [],
    additionalInformation: undefined
  }
  formRef.value?.resetFields()
}
</script>
