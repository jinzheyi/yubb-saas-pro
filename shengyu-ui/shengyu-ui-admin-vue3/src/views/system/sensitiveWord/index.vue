<template>
  <!-- 搜索工作栏 -->
  <ContentWrap>
    <el-form
      ref="queryFormRef"
      :inline="true"
      :model="queryParams"
      class="-mb-15px"
      label-width="68px"
    >
      <el-form-item :label="$t('ui.sensitiveWord')" prop="name">
        <el-input
          v-model="queryParams.name"
          class="!w-240px"
          clearable
          :placeholder="$t('v.k0659')"
          @keyup.enter="handleQuery"
        />
      </el-form-item>
      <el-form-item :label="$t('ui.label')" prop="tag">
        <el-select
          v-model="queryParams.tag"
          class="!w-240px"
          clearable
          :placeholder="$t('v.k0727')"
          @keyup.enter="handleQuery"
        >
          <el-option v-for="tag in tagList" :key="tag" :label="tag" :value="tag" />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('ui.status')" prop="status">
        <el-select v-model="queryParams.status" class="!w-240px" clearable :placeholder="$t('v.k0713')">
          <el-option
            v-for="dict in getIntDictOptions(DICT_TYPE.COMMON_STATUS)"
            :key="dict.value"
            :label="dict.label"
            :value="dict.value"
            class="!w-240px"
          />
        </el-select>
      </el-form-item>
      <el-form-item :label="$t('ui.createTime')" prop="createTime">
        <el-date-picker
          v-model="queryParams.createTime"
          :default-time="[new Date('1 00:00:00'), new Date('1 23:59:59')]"
          class="!w-240px"
          :end-placeholder="$t('ui.endDate')"
          :start-placeholder="$t('ui.startDate')"
          type="daterange"
          value-format="YYYY-MM-DD HH:mm:ss"
        />
      </el-form-item>
      <el-form-item>
        <el-button @click="handleQuery">
          <Icon class="mr-5px" icon="ep:search" />
          {{ $t('ui.search') }}
        </el-button>
        <el-button @click="resetQuery">
          <Icon class="mr-5px" icon="ep:refresh" />
          {{ $t('ui.reset') }}
        </el-button>
        <el-button
          v-hasPermi="['system:sensitive-word:create']"
          plain
          type="primary"
          @click="openForm('create')"
        >
          <Icon class="mr-5px" icon="ep:plus" />
          {{ $t('ui.add') }}
        </el-button>
        <el-button
          v-hasPermi="['system:sensitive-word:export']"
          :loading="exportLoading"
          plain
          type="success"
          @click="handleExport"
        >
          <Icon class="mr-5px" icon="ep:download" />
          {{ $t('ui.export') }}
        </el-button>
        <el-button plain type="warning" @click="openTestForm">
          <Icon class="mr-5px" icon="ep:document-checked" />
          {{ $t('ui.test') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <!-- 列表 -->
  <ContentWrap>
    <el-table v-loading="loading" :data="list">
      <el-table-column align="center" :label="$t('ui.id')" prop="id" />
      <el-table-column align="center" :label="$t('ui.sensitiveWord')" prop="name" />
      <el-table-column align="center" :label="$t('ui.status')" prop="status">
        <template #default="scope">
          <dict-tag :type="DICT_TYPE.COMMON_STATUS" :value="scope.row.status" />
        </template>
      </el-table-column>
      <el-table-column align="center" :label="$t('ui.description')" prop="description" />
      <el-table-column align="center" :label="$t('ui.label')" prop="tags">
        <template #default="scope">
          <el-tag
            v-for="tag in scope.row.tags"
            :key="tag"
            :disable-transitions="true"
            class="mr-5px"
          >
            {{ tag }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column align="center" :label="$t('v.k0448')" width="100">
        <template #default="scope">
          <el-tag v-if="scope.row.builtin === 1" type="warning" size="small">{{ $t('v.k0546') }}</el-tag>
          <el-tag v-else size="small">{{ $t('v.k0575') }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column
        :formatter="dateFormatter"
        align="center"
        :label="$t('ui.createTime')"
        prop="createTime"
        width="180"
      />
      <el-table-column align="center" :label="$t('ui.actions')">
        <template #default="scope">
          <template v-if="scope.row.builtin !== 1">
            <el-button
              v-hasPermi="['system:sensitive-word:update']"
              link
              type="primary"
              @click="openForm('update', scope.row.id)"
            >
              {{ $t('ui.edit') }}
            </el-button>
            <el-button
              v-hasPermi="['system:sensitive-word:delete']"
              link
              type="danger"
              @click="handleDelete(scope.row.id)"
            >
              {{ $t('ui.delete') }}
            </el-button>
          </template>
          <span v-else class="text-12px text-gray-400">{{ $t('v.k0499') }}</span>
        </template>
      </el-table-column>
    </el-table>
    <!-- 分页 -->
    <Pagination
      v-model:limit="queryParams.pageSize"
      v-model:page="queryParams.pageNo"
      :total="total"
      @pagination="getList"
    />
  </ContentWrap>

  <!-- 表单弹窗：添加/修改 -->
  <SensitiveWordForm ref="formRef" @success="getList" />

  <!-- 表单弹窗：测试敏感词 -->
  <SensitiveWordTestForm ref="testFormRef" />
</template>
<script lang="ts" setup>
import { DICT_TYPE, getIntDictOptions } from '@/utils/dict'
import { dateFormatter } from '@/utils/formatTime'
import download from '@/utils/download'
import * as SensitiveWordApi from '@/api/system/sensitiveWord'
import SensitiveWordForm from './SensitiveWordForm.vue'
import SensitiveWordTestForm from './SensitiveWordTestForm.vue'

defineOptions({ name: 'SystemSensitiveWord' })

const message = useMessage() // 消息弹窗
const { t } = useI18n() // 国际化

const loading = ref(true) // 列表的加载中
const total = ref(0) // 列表的总页数
const list = ref([]) // 列表的数据
const queryParams = reactive({
  pageNo: 1,
  pageSize: 10,
  name: undefined,
  tag: undefined,
  status: undefined,
  createTime: []
})
const queryFormRef = ref() // 搜索的表单
const exportLoading = ref(false) // 导出的加载中
const tagList = ref([]) // 标签数组

/** 查询列表 */
const getList = async () => {
  loading.value = true
  try {
    const data = await SensitiveWordApi.getSensitiveWordPage(queryParams)
    list.value = data.list
    total.value = data.total
  } finally {
    loading.value = false
  }
}

/** 搜索按钮操作 */
const handleQuery = () => {
  queryParams.pageNo = 1
  getList()
}

/** 重置按钮操作 */
const resetQuery = () => {
  queryFormRef.value.resetFields()
  handleQuery()
}

/** 添加/修改操作 */
const formRef = ref()
const openForm = (type: string, id?: number) => {
  formRef.value.open(type, id)
}

/** 测试敏感词按钮操作 */
const testFormRef = ref()
const openTestForm = () => {
  testFormRef.value.open()
}

/** 删除按钮操作 */
const handleDelete = async (id: number) => {
  try {
    // 删除的二次确认
    await message.delConfirm()
    // 发起删除
    await SensitiveWordApi.deleteSensitiveWord(id)
    message.success(t('common.delSuccess'))
    // 刷新列表
    await getList()
  } catch {}
}

/** 导出按钮操作 */
const handleExport = async () => {
  try {
    // 导出的二次确认
    await message.exportConfirm()
    // 发起导出
    exportLoading.value = true
    const data = await SensitiveWordApi.exportSensitiveWord(queryParams)
    download.excel(data, '敏感词.xls')
  } catch {
  } finally {
    exportLoading.value = false
  }
}

/** 初始化 **/
onMounted(async () => {
  await getList()
  // 获得 Tag 标签列表
  tagList.value = await SensitiveWordApi.getSensitiveWordTagList()
})
</script>
