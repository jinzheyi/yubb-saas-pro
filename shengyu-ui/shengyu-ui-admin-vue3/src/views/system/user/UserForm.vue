<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="100px"
    >
      <el-row>
        <el-col :span="12">
          <el-form-item :label="$t('ui.nickname')" prop="nickname">
            <el-input v-model="formData.nickname" :placeholder="$t('v.k0674')" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item :label="$t('ui.department')" prop="deptIdList">
            <el-tree-select
              multiple
              v-model="formData.deptIdList"
              :data="deptList"
              :props="defaultProps"
              check-strictly
              node-key="id"
              :placeholder="$t('v.k0719')"
            />
          </el-form-item>
        </el-col>
      </el-row>
      <el-row>
        <el-col :span="12">
          <el-form-item v-if="formData.id === undefined" :label="$t('ui.emailAccount')" prop="username">
            <template #label>
              <Tooltip
                message="现阶段以邮箱作为成员登录主账号。新增后成员处于待确认加入状态，成员登录并切换到本企业后才正式加入。"
                :title="$t('ui.emailAccount')"
              />
            </template>
            <el-input v-model="formData.username" :placeholder="$t('v.k0651')" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item v-if="formData.id === undefined" :label="$t('ui.mobile')" prop="mobile">
            <template #label>
              <Tooltip
                message="手机号为预留字段，当前不依赖短信验证码；后续配置短信后可用于辅助登录、验证与找回。"
                :title="$t('ui.mobile')"
              />
            </template>
            <el-input v-model="formData.mobile" maxlength="11" :placeholder="$t('v.k0650')" />
          </el-form-item>
        </el-col>
      </el-row>
      <el-row>
        <el-col :span="12">
          <el-form-item :label="$t('ui.post')">
            <el-select v-model="formData.postIds" multiple :placeholder="$t('ui.pleaseSelect')">
              <el-option
                v-for="item in postList"
                :key="item.id"
                :label="item.name"
                :value="item.id!"
              />
            </el-select>
          </el-form-item>
        </el-col>
      </el-row>
      <el-row>
        <el-col :span="24">
          <el-form-item :label="$t('ui.remark')">
            <el-input v-model="formData.remark" :placeholder="$t('ui.enterContent')" type="textarea" />
          </el-form-item>
        </el-col>
      </el-row>
    </el-form>
    <template #footer>
      <el-button :disabled="formLoading" type="primary" @click="submitForm">{{ $t('v.k0525') }}</el-button>
      <el-button @click="dialogVisible = false">{{ $t('v.k0173') }}</el-button>
    </template>
  </Dialog>
</template>
<script lang="ts" setup>
import { CommonStatusEnum } from '@/utils/constants'
import { defaultProps, handleTree } from '@/utils/tree'
import * as PostApi from '@/api/system/post'
import * as DeptApi from '@/api/system/dept'
import * as UserApi from '@/api/system/user'
import { FormRules } from 'element-plus'

defineOptions({ name: 'SystemUserForm' })

const { t } = useI18n() // 国际化
const message = useMessage() // 消息弹窗

const dialogVisible = ref(false) // 弹窗的是否展示
const dialogTitle = ref('') // 弹窗的标题
const formLoading = ref(false) // 表单的加载中：1）修改时的数据加载；2）提交的按钮禁用
const formType = ref('') // 表单的类型：create - 新增；update - 修改
const formData = ref({
  nickname: '',
  deptIdList: [],
  mobile: '',
  email: '',
  id: undefined,
  username: '',
  sex: undefined,
  postIds: [],
  remark: '',
  status: CommonStatusEnum.ENABLE,
  roleIds: []
})
const formRules = reactive<FormRules>({
  nickname: [{ required: true, message: '用户昵称不能为空', trigger: 'blur' }],
  username: [
    {
      required: true,
      message: '成员邮箱账号不能为空',
      trigger: ['blur', 'change']
    },
    {
      type: 'email',
      message: '请输入正确的邮箱账号地址',
      trigger: ['blur', 'change']
    }
  ],
  mobile: [
    {
      pattern: /^1[3-9]\d{9}$/,
      message: '请输入正确的手机号码',
      trigger: 'blur'
    }
  ]
})
const formRef = ref() // 表单 Ref
const deptList = ref<Tree[]>([]) // 树形结构
const postList = ref([] as PostApi.PostVO[]) // 岗位列表

/** 打开弹窗 */
const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = type === 'create' ? t('ui.inviteMember') : t('action.' + type)
  formType.value = type
  resetForm()
  formLoading.value = true
  try {
    // 修改时，设置数据
    if (id) {
      const detail = await UserApi.getUser(id)
      formData.value = {
        ...detail,
        deptIdList: Array.isArray(detail?.deptIdList) ? detail.deptIdList : [],
        postIds: Array.isArray(detail?.postIds) ? detail.postIds : []
      }
    }
    // 并行加载部门树与岗位列表
    const [depts, posts] = await Promise.all([
      DeptApi.getSimpleDeptList(),
      PostApi.getSimplePostList()
    ])
    deptList.value = handleTree(depts)
    postList.value = posts
  } catch (e) {
    message.error('加载成员或组织数据失败，请重试')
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
    const payload = {
      ...formData.value,
      nickname: (formData.value.nickname || '').trim(),
      username: (formData.value.username || '').trim().toLowerCase(),
      mobile: (formData.value.mobile || '').trim()
    } as unknown as UserApi.UserVO
    if (formType.value === 'create') {
      if (isBlank(payload.username)) {
        message.error('成员邮箱账号不能为空')
        return
      }
      await UserApi.createUser(payload)
      message.success('邀请已发送，成员登录并切换至本企业后正式加入')
    } else {
      await UserApi.updateUser(payload)
      message.success(t('common.updateSuccess'))
    }
    dialogVisible.value = false
    // 发送操作成功的事件
    emit('success')
  } finally {
    formLoading.value = false
  }
}

const isBlank = function (str?: string) {
  return str === '' || str === null || str === undefined;
}

/** 重置表单 */
const resetForm = () => {
  formData.value = {
    nickname: '',
    deptIdList: [],
    mobile: '',
    email: '',
    id: undefined,
    username: '',
    sex: undefined,
    postIds: [],
    remark: '',
    status: CommonStatusEnum.ENABLE,
    roleIds: []
  }
  formRef.value?.resetFields()
}
</script>
