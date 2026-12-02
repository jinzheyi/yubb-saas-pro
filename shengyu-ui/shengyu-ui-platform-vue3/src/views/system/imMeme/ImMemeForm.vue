<template>
  <Dialog v-model="dialogVisible" :title="dialogTitle" width="600px">
    <el-form
      ref="formRef"
      v-loading="formLoading"
      :model="formData"
      :rules="formRules"
      label-width="95px"
    >
      <el-form-item label="表情图片" prop="url">
        <div class="flex items-center gap-16px">
          <el-upload
            action="#"
            :show-file-list="false"
            accept="image/png,image/jpeg,image/gif,image/webp"
            :http-request="handleCustomUpload"
          >
            <el-button type="primary" plain :loading="uploading">
              <Icon icon="ep:upload" class="mr-5px" />
              上传图片（主文件配置）
            </el-button>
          </el-upload>
          <el-image
            v-if="formData.url"
            class="h-72px w-72px rounded-8px border border-gray-200 bg-gray-50"
            :src="resolvePreviewUrl(formData.url)"
            :preview-src-list="[resolvePreviewUrl(formData.url)]"
            preview-teleported
            fit="contain"
          />
        </div>
        <el-input
          v-model="formData.url"
          class="mt-8px"
          placeholder="上传后自动回填，或填写有效图片 URL"
          clearable
        />
      </el-form-item>
      <el-form-item label="表情标题" prop="title">
        <el-input v-model="formData.title" placeholder="请输入表情标题（如：早安、摸鱼）" />
      </el-form-item>
      <el-form-item label="搜索标签" prop="tags">
        <el-input
          v-model="formData.tags"
          placeholder="多个标签用英文逗号分隔，如：摸鱼,喝茶,moyu"
        />
      </el-form-item>
      <el-row :gutter="16">
        <el-col :span="12">
          <el-form-item label="排序序号" prop="sortNo">
            <el-input-number v-model="formData.sortNo" :min="0" :max="9999" class="!w-full" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item label="状态" prop="status">
            <el-radio-group v-model="formData.status">
              <el-radio :value="0">正常</el-radio>
              <el-radio :value="1">停用</el-radio>
            </el-radio-group>
          </el-form-item>
        </el-col>
      </el-row>
      <el-row :gutter="16">
        <el-col :span="8">
          <el-form-item label="宽度" prop="width">
            <el-input-number v-model="formData.width" :min="0" class="!w-full" />
          </el-form-item>
        </el-col>
        <el-col :span="8">
          <el-form-item label="高度" prop="height">
            <el-input-number v-model="formData.height" :min="0" class="!w-full" />
          </el-form-item>
        </el-col>
        <el-col :span="8">
          <el-form-item label="媒体类型" prop="mimeType">
            <el-input v-model="formData.mimeType" placeholder="image/jpeg" />
          </el-form-item>
        </el-col>
      </el-row>
    </el-form>
    <template #footer>
      <el-button @click="dialogVisible = false">取 消</el-button>
      <el-button type="primary" :loading="formLoading" @click="submitForm">确 定</el-button>
    </template>
  </Dialog>
</template>

<script lang="ts" setup>
import type { UploadRequestOptions } from 'element-plus'
import * as ImMemeApi from '@/api/system/imMeme'

defineOptions({ name: 'ImMemeForm' })

const emit = defineEmits(['success'])
const message = useMessage()

const dialogVisible = ref(false)
const dialogTitle = ref('')
const formLoading = ref(false)
const uploading = ref(false)
const formType = ref('')
const formRef = ref()

const formData = ref<ImMemeApi.ImMemeVO>({
  id: undefined,
  title: '',
  url: '',
  thumbUrl: '',
  width: 0,
  height: 0,
  mimeType: 'image/jpeg',
  tags: '',
  sortNo: 100,
  status: 0
})

const formRules = reactive({
  title: [{ required: true, message: '表情标题不能为空', trigger: 'blur' }],
  url: [{ required: true, message: '图片地址不能为空', trigger: 'blur' }]
})

const open = async (type: string, id?: number) => {
  dialogVisible.value = true
  dialogTitle.value = type === 'create' ? '新增斗图表情' : '编辑斗图表情'
  formType.value = type
  resetForm()
  if (id) {
    formLoading.value = true
    try {
      formData.value = await ImMemeApi.getImMeme(id)
    } finally {
      formLoading.value = false
    }
  }
}
defineExpose({ open })

const handleCustomUpload = async (options: UploadRequestOptions) => {
  uploading.value = true
  try {
    const res = await ImMemeApi.uploadImMemeImage(options.file)
    formData.value.url = res.url
    formData.value.thumbUrl = res.url
    formData.value.mimeType = res.mimeType || 'image/jpeg'
    formData.value.width = res.width || 0
    formData.value.height = res.height || 0
    message.success('图片上传成功')
  } finally {
    uploading.value = false
  }
}

const submitForm = async () => {
  await formRef.value?.validate()
  formLoading.value = true
  try {
    const payload = {
      ...formData.value,
      thumbUrl: formData.value.thumbUrl || formData.value.url
    }
    if (formType.value === 'create') {
      await ImMemeApi.createImMeme(payload)
      message.success('新增成功')
    } else {
      await ImMemeApi.updateImMeme(payload)
      message.success('更新成功')
    }
    dialogVisible.value = false
    emit('success')
  } finally {
    formLoading.value = false
  }
}

const resetForm = () => {
  formData.value = {
    id: undefined,
    title: '',
    url: '',
    thumbUrl: '',
    width: 0,
    height: 0,
    mimeType: 'image/jpeg',
    tags: '',
    sortNo: 100,
    status: 0
  }
  formRef.value?.resetFields()
}

const resolvePreviewUrl = (rawUrl?: string) => {
  if (!rawUrl) return ''
  try {
    const parsed = new URL(rawUrl)
    const baseUrl = import.meta.env.VITE_BASE_URL
    if (
      baseUrl &&
      (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') &&
      parsed.hostname.endsWith('.local') &&
      parsed.pathname.includes('/infra/file/')
    ) {
      const targetBase = new URL(baseUrl)
      parsed.protocol = targetBase.protocol
      parsed.host = targetBase.host
      return parsed.toString()
    }
  } catch {
    // 忽略非标准 URL
  }
  return rawUrl
}
</script>
