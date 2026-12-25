<template>
  <div class="bpm-basic-table">
    <!-- 搜索表单 -->
    <el-card v-if="searchSchemas.length > 0" shadow="never" class="mb-3">
      <el-form :inline="true" :model="searchModel" class="bpm-search-form" @submit.prevent>
        <el-form-item
          v-for="item in searchSchemas"
          :key="item.field"
          :label="translateIfKey(item.label)"
        >
          <el-select
            v-if="item.component === 'Select' || item.component === 'JDictSelectTag' || item.component === 'JSelectUserByDept'"
            v-model="searchModel[item.field]"
            :multiple="!!getCompProps(item).multiple"
            clearable
            filterable
            style="width: 180px"
            :placeholder="translateIfKey(getCompProps(item).placeholder) || ($t('common.selectText') + ' ' + translateIfKey(item.label))"
            @change="handleSearch"
          >
            <el-option
              v-for="opt in getFieldOptions(item)"
              :key="opt.value"
              :label="translateIfKey(opt.label)"
              :value="opt.value"
            />
          </el-select>
          <el-date-picker
            v-else-if="item.component === 'DatePicker'"
            v-model="searchModel[item.field]"
            v-bind="getDateProps(item)"
            style="width: 200px"
            @change="handleSearch"
          />
          <el-input
            v-else
            v-model="searchModel[item.field]"
            clearable
            style="width: 180px"
            :placeholder="translateIfKey(getCompProps(item).placeholder) || ($t('common.inputText') + ' ' + translateIfKey(item.label))"
            @keyup.enter="handleSearch"
          />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSearch">{{ $t('ui.query') }}</el-button>
          <el-button @click="handleReset">{{ $t('ui.reset') }}</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <el-card shadow="never">
      <div v-if="$slots.toolbar || tableProps.title" class="mb-3 flex items-center justify-between">
        <div class="text-base font-medium">{{ translateIfKey(tableProps.title) }}</div>
        <div class="flex items-center gap-2">
          <slot name="toolbar"></slot>
        </div>
      </div>

      <el-table
        ref="elTableRef"
        v-loading="loading"
        :data="tableData"
        :row-key="tableProps.rowKey || 'id'"
        border
        stripe
        style="width: 100%"
        @selection-change="handleSelectionChange"
      >
        <el-table-column v-if="tableProps.rowSelection" type="selection" width="48" align="center" />
        <el-table-column v-if="showIndexColumn" type="index" :label="$t('ui.index')" width="64" align="center" />
        <el-table-column
          v-for="col in columns"
          :key="col.dataIndex || col.key"
          :prop="col.dataIndex"
          :label="translateIfKey(col.title)"
          :width="col.width"
          :min-width="col.minWidth || 120"
          :align="col.align || 'left'"
        >
          <template #default="{ row }">
            <slot name="bodyCell" :column="{ ...col, key: col.key || col.dataIndex }" :record="row">
              <CellRenderer v-if="col.customRender" :col="col" :row="row" />
              <template v-else>{{ row[col.dataIndex] }}</template>
            </slot>
          </template>
        </el-table-column>
        <el-table-column v-if="$slots.action" :label="$t('ui.actions')" fixed="right" :width="actionWidth" align="center">
          <template #default="{ row }">
            <slot name="action" :record="row"></slot>
          </template>
        </el-table-column>
      </el-table>

      <div v-if="total > 0" class="mt-4 flex justify-end">
        <el-pagination
          v-model:current-page="pageNum"
          v-model:page-size="pageSize"
          :total="total"
          layout="total, prev, pager, next, sizes"
          @current-change="reload"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>
  </div>
</template>

<script lang="ts" setup>
import { computed, defineComponent, h, isVNode, onMounted, reactive, ref } from 'vue'
import userApi from '@/api/bpm/system/user'
import { bt, translateIfKey } from '@/utils/bpmI18n'

const CellRenderer = defineComponent({
  props: {
    col: { type: Object, required: true },
    row: { type: Object, required: true }
  },
  setup(props) {
    return () => {
      const value = props.row[props.col.dataIndex]
      const rendered = props.col.customRender({ value, text: value, record: props.row })
      if (isVNode(rendered)) return rendered
      return h('span', rendered ?? '')
    }
  }
})

withDefaults(
  defineProps<{
    showIndexColumn?: boolean
    indexColumnProps?: Record<string, any>
  }>(),
  {
    showIndexColumn: false,
    indexColumnProps: () => ({})
  }
)

const emit = defineEmits(['register'])

const elTableRef = ref<any>(null)
const tableProps = ref<Record<string, any>>({})
const tableData = ref<any[]>([])
const selectedRows = ref<any[]>([])
const searchModel = reactive<Record<string, any>>({})
const userOptions = ref<Array<{ label: string; value: any }>>([])
const apiOptions = reactive<Record<string, Array<{ label: string; value: any }>>>({})
const loading = ref(false)
const total = ref(0)
const pageNum = ref(1)
const pageSize = ref(10)

const columns = computed(() => tableProps.value.columns || [])
const searchSchemas = computed(() => tableProps.value.formConfig?.schemas || [])
const actionWidth = computed(() => tableProps.value.actionColumn?.width || 220)

const INSTANCE_STATE_OPTIONS = computed(() => [
  { label: bt('bpm.k0126'), value: '-3' },
  { label: bt('bpm.k0524'), value: '-2' },
  { label: bt('bpm.k0781'), value: '-1' },
  { label: bt('bpm.k0445'), value: '0' },
  { label: bt('bpm.k0462'), value: '1' },
  { label: bt('bpm.k0466'), value: '2' },
  { label: bt('bpm.k0721'), value: '3' },
  { label: bt('bpm.k1317'), value: '4' },
  { label: bt('bpm.k0571'), value: '5' },
  { label: bt('bpm.k1093'), value: '6' },
  { label: bt('bpm.k1085'), value: '7' }
])

function getCompProps(item: any) {
  if (typeof item.componentProps === 'function') {
    return item.componentProps({ formModel: searchModel }) || {}
  }
  return item.componentProps || {}
}

function getDateProps(item: any) {
  const compProps = getCompProps(item)
  return {
    type: compProps.type || 'datetime',
    valueFormat: compProps.valueFormat || 'YYYY-MM-DD HH:mm:ss',
    format: compProps.format || 'YYYY-MM-DD HH:mm:ss',
    placeholder:
      translateIfKey(compProps.placeholder) ||
      bt('common.selectText') + ' ' + translateIfKey(item.label),
    clearable: true
  }
}

function getFieldOptions(item: any) {
  const compProps = getCompProps(item)
  if (Array.isArray(compProps.options)) return compProps.options
  if (apiOptions[item.field]?.length) return apiOptions[item.field]
  if (item.component === 'JSelectUserByDept') return userOptions.value
  if (compProps.dictCode === 'flow_instance_state') return INSTANCE_STATE_OPTIONS.value
  return []
}

const apiOptionsInFlight: Record<string, Promise<void>> = {}
let userOptionsPromise: Promise<void> | null = null

async function ensureApiOptions(schemas: any[]) {
  for (const item of schemas || []) {
    if (!item || typeof getCompProps(item).api !== 'function') continue
    if (apiOptions[item.field]?.length) continue
    if (apiOptionsInFlight[item.field]) {
      await apiOptionsInFlight[item.field]
      continue
    }
    const compProps = getCompProps(item)
    const p = (async () => {
      try {
        const res: any = await compProps.api()
        const rawList = Array.isArray(res) ? res : res?.data || res?.list || res?.records || []
        apiOptions[item.field] = (Array.isArray(rawList) ? rawList : []).map((row: any) => {
          if (compProps.labelField || compProps.valueField) {
            return {
              label: String(row?.[compProps.labelField] ?? row?.label ?? row?.name ?? ''),
              value: row?.[compProps.valueField] ?? row?.value ?? row?.id
            }
          }
          return {
            label: String(row?.label ?? row?.name ?? row?.title ?? ''),
            value: row?.value ?? row?.id
          }
        })
      } catch {
        apiOptions[item.field] = []
      } finally {
        delete apiOptionsInFlight[item.field]
      }
    })()
    apiOptionsInFlight[item.field] = p
    await p
  }
}

async function ensureUserOptions() {
  if (userOptions.value.length > 0) return
  if (userOptionsPromise) return userOptionsPromise
  userOptionsPromise = (async () => {
    try {
      const res: any = await userApi.userPageApi({ page: 1, pageSize: 100 })
      userOptions.value = (res?.records || []).map((u: any) => ({
        label: u.realName || u.nickname || u.username,
        value: String(u.id)
      }))
    } catch {
      userOptions.value = []
    } finally {
      userOptionsPromise = null
    }
  })()
  return userOptionsPromise
}

function handleSizeChange() {
  pageNum.value = 1
  reload()
}

function handleSelectionChange(rows: any[]) {
  selectedRows.value = rows || []
}

function handleSearch() {
  pageNum.value = 1
  reload()
}

function handleReset() {
  Object.keys(searchModel).forEach((k) => {
    delete searchModel[k]
  })
  pageNum.value = 1
  reload()
}

async function reload(opt?: Record<string, any>) {
  const api = tableProps.value.api
  if (typeof api !== 'function') return
  if (opt?.page) pageNum.value = opt.page
  loading.value = true
  try {
    const rawParams: Record<string, any> = {
      ...searchModel,
      pageNo: pageNum.value,
      pageNum: pageNum.value,
      pageSize: pageSize.value
    }
    // JDictSelectTag multiple values arrive as array in Element Plus; convert to comma string for beforeFetch
    Object.keys(rawParams).forEach((k) => {
      if (Array.isArray(rawParams[k])) {
        rawParams[k] = rawParams[k].join(',')
      }
    })
    const queryParams =
      typeof tableProps.value.beforeFetch === 'function'
        ? tableProps.value.beforeFetch(rawParams) || rawParams
        : rawParams

    const res = await api(queryParams)
    const payload = res?.data || res || {}
    tableData.value = payload.records || payload.list || (Array.isArray(payload) ? payload : [])
    total.value = Number(payload.total ?? tableData.value.length ?? 0)
  } finally {
    loading.value = false
  }
}

const formMethods = {
  setFieldsValue(values: Record<string, any>) {
    Object.assign(searchModel, values || {})
  },
  resetFields() {
    Object.keys(searchModel).forEach((k) => {
      delete searchModel[k]
    })
  },
  getFieldsValue() {
    return { ...searchModel }
  },
  validate: async () => ({ ...searchModel })
}

const instance = {
  setProps(props: Record<string, any>) {
    tableProps.value = { ...tableProps.value, ...props }
    const schemas = props.formConfig?.schemas || []
    if (schemas.some((s: any) => s.component === 'JSelectUserByDept')) {
      ensureUserOptions()
    }
    ensureApiOptions(schemas)
  },
  reload,
  getForm: () => formMethods,
  setPagination(info: { current?: number; pageSize?: number }) {
    if (info?.current) pageNum.value = info.current
    if (info?.pageSize) pageSize.value = info.pageSize
  },
  getSelectRows: () => selectedRows.value,
  getSelectRowKeys: () => {
    const key = tableProps.value.rowKey || 'id'
    return selectedRows.value.map((r) => r[key])
  },
  clearSelectedRowKeys: () => {
    elTableRef.value?.clearSelection?.()
    selectedRows.value = []
  },
  getDataSource: () => tableData.value
}

onMounted(() => {
  emit('register', instance)
  const schemas = tableProps.value.formConfig?.schemas || []
  if (schemas.some((s: any) => s.component === 'JSelectUserByDept')) {
    ensureUserOptions()
  }
  ensureApiOptions(schemas)
  if (tableProps.value.api) {
    reload()
  }
})
</script>
