<template>
  <ContentWrap>
    <el-form
      ref="queryFormRef"
      class="-mb-15px"
      :model="queryParams"
      :inline="true"
      label-width="68px"
    >
      <el-form-item :label="$t('v.k0134')" prop="keyword">
        <el-input
          v-model="queryParams.keyword"
          :placeholder="$t('v.k0692')"
          clearable
          class="!w-240px"
          @keyup.enter="handleQuery"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.status')" prop="status">
        <el-select v-model="queryParams.status" :placeholder="$t('ui.selectStatus')" clearable class="!w-160px">
          <el-option :label="$t('v.k0465')" :value="0" />
          <el-option :label="$t('v.k0114')" :value="1" />
        </el-select>
      </el-form-item>
      <el-form-item>
        <el-button @click="handleQuery">
          <Icon icon="ep:search" class="mr-5px" />
          {{ $t('ui.search') }}
        </el-button>
        <el-button @click="resetQuery">
          <Icon icon="ep:refresh" class="mr-5px" />
          {{ $t('ui.reset') }}
        </el-button>
        <el-button
          type="primary"
          plain
          @click="openForm('create')"
          v-hasPermi="['system:im-meme:create']"
        >
          <Icon icon="ep:plus" class="mr-5px" />
          {{ $t('ui.add') }}
        </el-button>
        <el-button
          type="success"
          plain
          :loading="importing"
          @click="handleInitImport"
          v-hasPermi="['system:im-meme:import']"
        >
          <Icon icon="ep:download" class="mr-5px" />
          {{ $t('v.k0145') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <ContentWrap>
    <el-table v-loading="loading" :data="list" stripe>
      <el-table-column :label="$t('ui.id')" align="center" prop="id" width="80" />
      <el-table-column :label="$t('v.k0587')" align="center" width="110">
        <template #default="scope">
          <el-image
            class="h-60px w-60px rounded-6px border border-gray-200 bg-gray-50"
            :src="resolvePreviewUrl(scope.row.thumbUrl || scope.row.url)"
            :preview-src-list="[resolvePreviewUrl(scope.row.url)]"
            preview-teleported
            fit="contain"
          />
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0452')" align="center" prop="title" min-width="140" show-overflow-tooltip />
      <el-table-column :label="$t('v.k0367')" align="center" min-width="220">
        <template #default="scope">
          <div class="flex flex-wrap items-center justify-center gap-4px">
            <el-tag
              v-for="(tag, idx) in splitTags(scope.row.tags).slice(0, 4)"
              :key="idx"
              size="small"
              type="info"
            >
              {{ tag }}
            </el-tag>
            <el-tooltip
              v-if="splitTags(scope.row.tags).length > 4"
              :content="scope.row.tags"
              placement="top"
            >
              <el-tag size="small">+{{ splitTags(scope.row.tags).length - 4 }}</el-tag>
            </el-tooltip>
          </div>
        </template>
      </el-table-column>
      <el-table-column :label="$t('v.k0262')" align="center" width="160">
        <template #default="scope">
          <div class="text-12px text-gray-600">
            {{ scope.row.width || 0 }} × {{ scope.row.height || 0 }}
          </div>
          <div class="text-12px text-gray-400">
            {{ scope.row.mimeType || 'image/jpeg' }}
          </div>
        </template>
      </el-table-column>
      <el-table-column :label="$t('ui.sort')" align="center" prop="sortNo" width="80" />
      <el-table-column :label="$t('v.k0093')" align="center" prop="usageCount" width="95" />
      <el-table-column :label="$t('ui.status')" align="center" width="95">
        <template #default="scope">
          <el-switch
            v-model="scope.row.status"
            :active-value="0"
            :inactive-value="1"
            :disabled="!checkPermi(['system:im-meme:update'])"
            @change="handleStatusChange(scope.row)"
          />
        </template>
      </el-table-column>
      <el-table-column
        :label="$t('ui.createTime')"
        align="center"
        prop="createTime"
        width="175"
        :formatter="dateFormatter"
      />
      <el-table-column :label="$t('ui.actions')" align="center" fixed="right" width="140">
        <template #default="scope">
          <el-button
            link
            type="primary"
            @click="openForm('update', scope.row.id)"
            v-hasPermi="['system:im-meme:update']"
          >
            {{ $t('ui.edit') }}
          </el-button>
          <el-button
            link
            type="danger"
            @click="handleDelete(scope.row.id)"
            v-hasPermi="['system:im-meme:delete']"
          >
            {{ $t('ui.delete') }}
          </el-button>
        </template>
      </el-table-column>
    </el-table>

    <Pagination
      :total="total"
      v-model:page="queryParams.pageNo"
      v-model:limit="queryParams.pageSize"
      @pagination="getList"
    />
  </ContentWrap>

  <ImMemeForm ref="formRef" @success="getList" />
</template>

<script lang="ts" setup>
import { dateFormatter } from '@/utils/formatTime'
import { checkPermi } from '@/utils/permission'
import * as ImMemeApi from '@/api/system/imMeme'
import ImMemeForm from './ImMemeForm.vue'

defineOptions({ name: 'SystemImMeme' })

const message = useMessage()
const loading = ref(true)
const importing = ref(false)
const list = ref<ImMemeApi.ImMemeVO[]>([])
const total = ref(0)
const queryParams = reactive({
  pageNo: 1,
  pageSize: 10,
  keyword: undefined as string | undefined,
  status: undefined as number | undefined
})
const queryFormRef = ref()
const formRef = ref()

const splitTags = (tags?: string) => {
  if (!tags) return []
  return tags
    .split(',')
    .map((item) => item.trim())
    .filter(Boolean)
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

const getList = async () => {
  loading.value = true
  try {
    const data = await ImMemeApi.getImMemePage(queryParams)
    list.value = data.list
    total.value = data.total
  } finally {
    loading.value = false
  }
}

const handleQuery = () => {
  queryParams.pageNo = 1
  getList()
}

const resetQuery = () => {
  queryFormRef.value?.resetFields()
  handleQuery()
}

const openForm = (type: string, id?: number) => {
  formRef.value.open(type, id)
}

const handleStatusChange = async (row: ImMemeApi.ImMemeVO) => {
  try {
    const text = row.status === 0 ? '启用' : '停用'
    await ImMemeApi.updateImMemeStatus(row.id!, row.status)
    message.success(`${text}成功`)
  } catch {
    row.status = row.status === 0 ? 1 : 0
  }
}

const handleDelete = async (id: number) => {
  try {
    await message.delConfirm()
    await ImMemeApi.deleteImMeme(id)
    message.success('删除成功')
    await getList()
  } catch {}
}

const handleInitImport = async () => {
  try {
    await message.confirm(
      '将从 Gitee 仓库拉取 50 个精选斗图表情包，并通过当前环境主文件配置自动上传入库（已闭环的表情将自动跳过）。是否立即执行？'
    )
    importing.value = true
    const res = await ImMemeApi.initImportImMeme()
    message.success(
      `导入完成：计划 ${res.totalCount} 个，成功 ${res.importedCount} 个，跳过 ${res.skippedCount} 个，失败 ${res.failedCount} 个`
    )
    await getList()
  } catch {
  } finally {
    importing.value = false
  }
}

onMounted(() => {
  getList()
})
</script>
