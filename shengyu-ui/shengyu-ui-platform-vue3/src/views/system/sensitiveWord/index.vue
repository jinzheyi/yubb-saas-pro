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
      <el-form-item :label="$t('v.k0190')" prop="syncStatus">
        <el-select v-model="queryParams.syncStatus" clearable :placeholder="$t('v.k0712')" class="!w-240px">
          <el-option :label="$t('v.k0274')" :value="1" />
          <el-option :label="$t('v.k0438')" :value="0" />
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
          v-hasPermi="['system:sensitive-word:sync']"
          :disabled="selectedIds.length === 0"
          plain
          type="success"
          @click="handleSyncBatch(true)"
        >
          <Icon class="mr-5px" icon="ep:refresh-right" />
          {{ $t('v.k0335') }}
        </el-button>
        <el-button
          v-hasPermi="['system:sensitive-word:sync']"
          :disabled="selectedIds.length === 0"
          plain
          type="warning"
          @click="handleSyncBatch(false)"
        >
          <Icon class="mr-5px" icon="ep:remove" />
          {{ $t('v.k0334') }}
        </el-button>
      </el-form-item>
    </el-form>
  </ContentWrap>

  <!-- 列表 -->
  <ContentWrap>
    <el-table v-loading="loading" :data="list" @selection-change="handleSelectionChange">
      <el-table-column type="selection" width="55" />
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
      <el-table-column align="center" :label="$t('v.k0190')" prop="syncStatus" width="100">
        <template #default="scope">
          <el-tag v-if="scope.row.syncStatus === 1" type="success" size="small">{{ $t('v.k0274') }}</el-tag>
          <el-tag v-else type="info" size="small">{{ $t('v.k0438') }}</el-tag>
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
          <el-button
            v-hasPermi="['system:sensitive-word:update']"
            link
            type="primary"
            @click="openForm('update', scope.row.id)"
          >
            {{ $t('ui.edit') }}
          </el-button>
          <el-button
            v-if="scope.row.syncStatus === 1"
            v-hasPermi="['system:sensitive-word:sync']"
            link
            type="warning"
            @click="handleSync([scope.row.id], false)"
          >
            {{ $t('v.k0174') }}
          </el-button>
          <el-button
            v-else
            v-hasPermi="['system:sensitive-word:sync']"
            link
            type="success"
            @click="handleSync([scope.row.id], true)"
          >
            {{ $t('ui.sync') }}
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
</template>
<script lang="ts" setup>
import { DICT_TYPE, getIntDictOptions } from '@/utils/dict'
import { dateFormatter } from '@/utils/formatTime'
import * as SensitiveWordApi from '@/api/system/sensitiveWord'
import SensitiveWordForm from './SensitiveWordForm.vue'

defineOptions({ name: 'SystemSensitiveWord' })

const message = useMessage() // 消息弹窗
const { t } = useI18n() // 国际化

const loading = ref(true) // 列表的加载中
const total = ref(0) // 列表的总页数
const list = ref([]) // 列表的数据
const selectedIds = ref<number[]>([]) // 勾选的敏感词编号
const queryParams = reactive({
  pageNo: 1,
  pageSize: 10,
  name: undefined,
  tag: undefined,
  status: undefined,
  syncStatus: undefined,
  createTime: []
})
const queryFormRef = ref() // 搜索的表单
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

/** 勾选变化 */
const handleSelectionChange = (rows: SensitiveWordApi.SensitiveWordVO[]) => {
  selectedIds.value = rows.map((row) => row.id)
}

/** 添加/修改操作 */
const formRef = ref()
const openForm = (type: string, id?: number) => {
  formRef.value.open(type, id)
}

/** 删除按钮操作 */
const handleDelete = async (id: number) => {
  try {
    await message.delConfirm()
    await SensitiveWordApi.deleteSensitiveWord(id)
    message.success(t('common.delSuccess'))
    await getList()
  } catch {}
}

/** 同步 / 取消同步 */
const handleSync = async (ids: number[], sync: boolean) => {
  const tip = sync
    ? `确认将选中的 ${ids.length} 个敏感词同步到全部租户？租户端将显示为系统内置、不可编辑删除。`
    : `确认取消选中 ${ids.length} 个敏感词的同步？租户端对应的内置敏感词将被移除。`
  try {
    await message.confirm(tip)
    if (sync) {
      await SensitiveWordApi.syncSensitiveWordBatch(ids)
      message.success('同步成功')
    } else {
      await SensitiveWordApi.unsyncSensitiveWordBatch(ids)
      message.success('已取消同步')
    }
    await getList()
  } catch {}
}

/** 批量同步 / 取消同步 */
const handleSyncBatch = (sync: boolean) => {
  return handleSync(selectedIds.value, sync)
}

/** 初始化 **/
onMounted(async () => {
  await getList()
  // 获得 Tag 标签列表
  tagList.value = await SensitiveWordApi.getSensitiveWordTagList()
})
</script>
