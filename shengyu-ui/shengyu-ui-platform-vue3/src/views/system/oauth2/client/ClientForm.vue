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
            客户端编号
            <el-tooltip
              content="第三方系统对接的唯一应用标识（类似 AppKey），例如：erp-portal-prod"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="formData.clientId" placeholder="请输入客户端编号，示例：erp-portal-prod" />
      </el-form-item>
      <el-form-item prop="secret">
        <template #label>
          <span>
            客户端密钥
            <el-tooltip
              content="用于后端 /oauth2/token 与 /check-token 的 Basic Auth 鉴权密钥，请妥善保管"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input v-model="formData.secret" placeholder="请输入客户端密钥，示例：a1b2c3d4e5f67890" />
      </el-form-item>
      <el-form-item label="应用名" prop="name">
        <el-input v-model="formData.name" placeholder="请输入应用名" />
      </el-form-item>
      <el-form-item label="应用图标">
        <UploadImg v-model="formData.logo" :limit="1" />
      </el-form-item>
      <el-form-item label="应用描述">
        <el-input v-model="formData.description" placeholder="请输入应用名" type="textarea" />
      </el-form-item>
      <el-form-item label="状态" prop="status">
        <el-radio-group v-model="formData.status">
          <el-radio
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.value"
            :label="dict.value"
          >
            {{ dict.label }}
          </el-radio>
        </el-radio-group>
      </el-form-item>
      <el-form-item prop="accessTokenValiditySeconds">
        <template #label>
          <span>
            访问令牌有效期
            <el-tooltip
              content="access_token 有效时长（单位：秒）。默认 1800 秒（30 分钟），过期后需用 refresh_token 刷新"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input-number v-model="formData.accessTokenValiditySeconds" placeholder="单位：秒，示例：1800" />
      </el-form-item>
      <el-form-item prop="refreshTokenValiditySeconds">
        <template #label>
          <span>
            刷新令牌有效期
            <el-tooltip
              content="refresh_token 有效时长（单位：秒）。建议 2592000 秒（30 天），用于免密续期访问令牌"
              placement="top"
            >
              <Icon icon="ep:question-filled" />
            </el-tooltip>
          </span>
        </template>
        <el-input-number v-model="formData.refreshTokenValiditySeconds" placeholder="单位：秒，示例：2592000" />
      </el-form-item>
      <el-form-item prop="authorizedGrantTypes">
        <template #label>
          <span>
            授权类型
            <el-tooltip
              content="允许的 OAuth2 授权模式。三方 Web 联合登录常用 authorization_code + refresh_token（注：client_credentials 后端暂未支持）"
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
          placeholder="请选择授权类型，示例：authorization_code、refresh_token"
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
            授权范围
            <el-tooltip
              content="第三方可申请的权限范围，对应后端 @ss.hasScope 校验。常用内置值：user.read（读用户信息）、user.write（改用户信息），输入后按回车添加"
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
          placeholder="请输入授权范围并回车，示例：user.read、user.write"
          style="width: 500px"
        >
          <el-option v-for="scope in formData.scopes" :key="scope" :label="scope" :value="scope" />
        </el-select>
      </el-form-item>
      <el-form-item prop="autoApproveScopes">
        <template #label>
          <span>
            自动授权范围
            <el-tooltip
              content="勾选范围内的权限在用户登录后将自动静默授权并回跳，无需手动点击同意确认页；例如：user.read"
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
          placeholder="请选择自动授权范围，示例：user.read"
          style="width: 500px"
        >
          <el-option v-for="scope in formData.scopes" :key="scope" :label="scope" :value="scope" />
        </el-select>
      </el-form-item>
      <el-form-item prop="redirectUris">
        <template #label>
          <span>
            可重定向 URI 地址
            <el-tooltip
              content="授权成功后允许回跳的第三方回调地址白名单，需包含完整协议与路径（输入后按回车添加），示例：https://erp.example.com/sso/callback"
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
          placeholder="请输入回调地址并回车，示例：https://erp.example.com/sso/callback"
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
            权限
            <el-tooltip
              content="预留的客户端级 Spring Security 权限标识（如 ROLE_CLIENT），普通联合登录场景可留空"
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
          placeholder="可留空；如需配置示例：ROLE_CLIENT"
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
            资源
            <el-tooltip
              content="预留的资源服务器 ID（如 system-api），用于多微服务资源隔离，当前默认可留空"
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
          placeholder="可留空；如需配置示例：system-api"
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
            附加信息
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
      <el-button :disabled="formLoading" type="primary" @click="submitForm">确 定</el-button>
      <el-button @click="dialogVisible = false">取 消</el-button>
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
