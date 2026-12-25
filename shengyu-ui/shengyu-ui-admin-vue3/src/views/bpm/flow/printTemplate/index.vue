<template>
  <div class="p-4">
    <el-card shadow="never" class="mb-3" style="background: var(--el-fill-color-light)">
      <div class="flex items-start gap-3">
        <el-icon :size="22" class="mt-0.5" style="color: var(--el-color-primary)"><Printer /></el-icon>
        <div class="leading-6">
          <div class="font-bold mb-1">{{ $t('bpm.k0409') }}</div>
          <div class="text-sm" style="color: var(--el-text-color-secondary)">
            {{ $t('bpm.k0198') }}
          </div>
          <div class="text-sm mt-1" style="color: var(--el-text-color-secondary)">
            <b>{{ $t('bpm.k0129') }}</b>
            {{ $t('bpm.k0033') }} <span class="font-mono">${字段Key}</span> {{ $t('bpm.k0261') }}
          </div>
        </div>
      </div>
    </el-card>
    <el-card shadow="never">
      <div class="mb-3 flex flex-wrap items-center gap-2">
        <el-input v-model="query.name" :placeholder="$t('ui.templateName')" clearable style="width: 220px" @keyup.enter="handleSearch" />
        <el-button type="primary" @click="handleSearch">{{ $t('ui.query') }}</el-button>
        <el-button type="success" @click="openEdit()">{{ $t('bpm.k0758') }}</el-button>
      </div>
      <el-table v-loading="loading" :data="list" border stripe>
        <el-table-column prop="name" :label="$t('ui.templateName')" min-width="160" show-overflow-tooltip />
        <el-table-column prop="formTemplateId" :label="$t('ui.linkedFormTemplate')" width="130">
          <template #default="{ row }">
            <el-tag v-if="row.formTemplateId" size="small">{{ templateName(row.formTemplateId) || `#${row.formTemplateId}` }}</el-tag>
            <el-tag v-else size="small" type="info">{{ $t('bpm.k1411') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="paper" :label="$t('ui.paperSize')" width="90" />
        <el-table-column :label="$t('bpm.k1466')" width="80">
          <template #default="{ row }">
            <el-tag v-if="row.isDefault" size="small" type="success">{{ $t('bpm.k1466') }}</el-tag>
            <span v-else>-</span>
          </template>
        </el-table-column>
        <el-table-column :label="$t('ui.status')" width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 0 ? 'success' : 'info'" size="small">{{ row.status === 0 ? $t('bpm.k0346') : $t('bpm.k1022') }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="updateTime" :label="$t('ui.updateTime')" width="170" />
        <el-table-column :label="$t('ui.actions')" width="180" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">{{ $t('ui.edit') }}</el-button>
            <el-popconfirm :title="$t('bpm.k1000')" @confirm="handleDelete(row)">
              <template #reference>
                <el-button link type="danger">{{ $t('ui.delete') }}</el-button>
              </template>
            </el-popconfirm>
          </template>
        </el-table-column>
      </el-table>
      <div class="mt-3 flex justify-end">
        <el-pagination
          v-model:current-page="query.pageNo"
          v-model:page-size="query.pageSize"
          :total="total"
          :page-sizes="[10, 20, 50]"
          layout="total, sizes, prev, pager, next"
          @change="loadData"
        />
      </div>
    </el-card>

    <el-dialog v-model="editVisible" :title="editForm.id ? $t('bpm.k1070') : $t('bpm.k0758')" width="760px" append-to-body>
      <el-form :model="editForm" label-width="110px">
        <el-form-item :label="$t('ui.templateName')" required>
          <el-input v-model="editForm.name" :placeholder="$t('bpm.k0412')" maxlength="100" />
        </el-form-item>
        <el-form-item :label="$t('ui.linkedFormTemplate')">
          <el-select
            v-model="editForm.formTemplateId"
            filterable
            clearable
            :placeholder="$t('bpm.k1413')"
            style="width: 100%"
            @change="onTemplateChange"
          >
            <el-option v-for="t in formTemplateOptions" :key="t.id" :label="t.name" :value="t.id" />
          </el-select>
          <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
            {{ $t('bpm.k0189') }}
          </div>
        </el-form-item>
        <el-form-item :label="$t('ui.paperSize')">
          <el-select v-model="editForm.paper" style="width: 160px">
            <el-option value="A4" label="A4" />
            <el-option value="A5" label="A5" />
            <el-option value="letter" label="Letter" />
          </el-select>
        </el-form-item>
        <el-form-item :label="$t('ui.options')">
          <el-checkbox v-model="editForm.isDefault">{{ $t('bpm.k1160') }}</el-checkbox>
          <el-checkbox v-model="editForm.enabled">{{ $t('bpm.k0346') }}</el-checkbox>
        </el-form-item>
        <el-form-item :label="$t('bpm.k0408')" required>
          <div class="mb-2 w-full rounded" style="background: var(--el-fill-color-lighter); padding: 8px 12px">
            <div class="mb-2 flex flex-wrap items-center gap-2">
              <span class="text-xs" style="color: var(--el-text-color-secondary)"><b>{{ $t('bpm.k0954') }}</b></span>
              <el-button
                v-for="v in SYSTEM_PRINT_VARS"
                :key="v.key"
                size="small"
                plain
                @click="insertVariable(v.key)"
              >
                {{ v.label }}
              </el-button>
              <el-dropdown v-if="templateFields.length" trigger="click" @command="insertVariable">
                <el-button size="small" type="primary" plain>
                  表单字段（{{ templateFields.length }}）
                  <el-icon class="ml-1"><ArrowDown /></el-icon>
                </el-button>
                <template #dropdown>
                  <el-dropdown-menu style="max-height: 320px; overflow-y: auto">
                    <el-dropdown-item v-for="f in templateFields" :key="f.key" :command="f.key">
                      {{ f.label || f.key }} <span class="ml-2 font-mono text-xs" style="color: var(--el-text-color-secondary)">${{ '{' }}{{ f.key }}{{ '}' }}</span>
                    </el-dropdown-item>
                  </el-dropdown-menu>
                </template>
              </el-dropdown>
              <span v-else class="text-xs" style="color: var(--el-text-color-secondary)">
                {{ $t('bpm.k0166') }}
              </span>
            </div>
            <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
              {{ $t('bpm.k0304') }} <span class="font-mono">${$t('bpm.k0032')}</span>{{ $t('bpm.k1481') }}
            </div>
            <el-button link type="primary" size="small" class="mt-1" @click="fillSample">{{ $t('bpm.k0378') }}</el-button>
          </div>
          <el-input
            ref="contentRef"
            v-model="editForm.content"
            type="textarea"
            :rows="12"
            :placeholder="$t('bpm.k0020')"
          />
        </el-form-item>
        <el-form-item :label="$t('ui.remark')">
          <el-input v-model="editForm.remark" type="textarea" :rows="2" maxlength="500" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="editVisible = false">{{ $t('ui.cancel') }}</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">{{ $t('ui.save') }}</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
  defineOptions({ name: 'BpmPrintTemplate' })
  import { reactive, ref, onMounted } from 'vue'
  import { ElMessage } from 'element-plus'
  import { ArrowDown, Printer } from '@element-plus/icons-vue'
  import {
    pagePrintTemplateApi,
    savePrintTemplateApi,
    deletePrintTemplateApi,
    type PrintTemplateVO
  } from '@/api/bpm/printTemplate'
  import formTemplateApi from '@/api/bpm/formtemplate'
  import { extractFlatFormFields } from '@/components/flowComponents/scWorkflow/utils/formFields'
  import { insertAtCursor } from '@/components/flowComponents/scWorkflow/utils/codeField'
import { bt } from '@/utils/bpmI18n'

  /** 套打可用的系统变量 */
  const SYSTEM_PRINT_VARS = [
    { key: 'processName', label: bt('bpm.k0887') },
    { key: 'createBy', label: bt('bpm.k0270') },
    { key: 'createTime', label: bt('bpm.k0283') },
    { key: 'processNo', label: bt('bpm.k0442') }
  ]

  const contentRef = ref<any>()
  const formTemplateOptions = ref<any[]>([])
  const templateFields = ref<Array<{ key: string; label: string }>>([])

  const loadFormTemplates = async () => {
    try {
      const res: any = await formTemplateApi.formTemplateSimpleListApi({ page: 1, pageSize: 500 })
      formTemplateOptions.value = res?.records || res?.list || []
    } catch {
      formTemplateOptions.value = []
    }
  }

  /** 读取所选表单模板的字段列表，供「点击插入变量」 */
  const onTemplateChange = async (id?: number | string) => {
    templateFields.value = []
    if (!id) return
    try {
      const detail: any = await formTemplateApi.formTemplateDetailApi(id)
      let raw = detail?.content ?? detail?.formStructure ?? detail?.formJson ?? detail?.structure
      if (typeof raw === 'string') raw = JSON.parse(raw)
      const structure = raw?.formStructure || raw || {}
      templateFields.value = extractFlatFormFields(structure, false).map((f: any) => ({
        key: f.key,
        label: f.label || f.key
      }))
    } catch {
      templateFields.value = []
    }
  }

  /** 在光标处插入 ${变量} */
  const insertVariable = (key: string) => {
    const textarea = contentRef.value?.textarea ?? contentRef.value?.$el?.querySelector('textarea')
    if (!insertAtCursor(textarea, `\${${key}}`)) {
      editForm.content = `${editForm.content}\${${key}}`
    }
  }

  const loading = ref(false)
  const saving = ref(false)
  const list = ref<PrintTemplateVO[]>([])
  const total = ref(0)
  const query = reactive({ name: '', pageNo: 1, pageSize: 10 })
  const editVisible = ref(false)
  const editForm = reactive<any>({
    id: undefined,
    name: '',
    formTemplateId: '',
    paper: 'A4',
    isDefault: false,
    enabled: true,
    content: '',
    remark: ''
  })

  const handleSearch = () => {
    query.pageNo = 1
    loadData()
  }

  const loadData = async () => {
    loading.value = true
    try {
      const res = await pagePrintTemplateApi({
        name: query.name || undefined,
        pageNo: query.pageNo,
        pageSize: query.pageSize
      })
      list.value = res?.records || []
      total.value = Number(res?.total || 0)
    } finally {
      loading.value = false
    }
  }

  const openEdit = (row?: any) => {
    Object.assign(editForm, {
      id: row?.id,
      name: row?.name || '',
      formTemplateId: row?.formTemplateId ?? '',
      paper: row?.paper || 'A4',
      isDefault: Boolean(row?.isDefault),
      enabled: row?.status === 0 || !row,
      content: row?.content || '',
      remark: row?.remark || ''
    })
    editVisible.value = true
    onTemplateChange(editForm.formTemplateId)
  }

  const templateName = (id?: number | string) => formTemplateOptions.value.find((t) => String(t.id) === String(id))?.name

  const fillSample = () => {
    editForm.content = [
      '<div style="font-family: Microsoft YaHei, sans-serif; padding: 24px;">',
      '  <h2 style="text-align: center; margin: 0 0 4px;">员工请假审批单</h2>',
      '  <p style="text-align: center; color: #888; margin: 0 0 16px;">实例编号：${processNo}</p>',
      '  <table border="1" cellspacing="0" cellpadding="8" style="width: 100%; border-collapse: collapse;">',
      '    <tr><td style="width: 120px; background: #f5f5f5;">流程名称</td><td>${processName}</td></tr>',
      '    <tr><td style="background: #f5f5f5;">申请人</td><td>${createBy}</td></tr>',
      '    <tr><td style="background: #f5f5f5;">申请时间</td><td>${createTime}</td></tr>',
      '    <tr><td style="background: #f5f5f5;">请假天数</td><td>${days}</td></tr>',
      '    <tr><td style="background: #f5f5f5;">请假事由</td><td>${reason}</td></tr>',
      '  </table>',
      '  <p style="margin-top: 24px; color: #888; font-size: 12px;">本单由流程引擎套打生成，无需盖章视同原件</p>',
      '</div>'
    ].join('\n')
  }

  const handleSave = async () => {
    if (!editForm.name || !editForm.content) {
      ElMessage.warning(bt('bpm.k1209'))
      return
    }
    saving.value = true
    try {
      await savePrintTemplateApi({
        id: editForm.id,
        formTemplateId: editForm.formTemplateId ? String(editForm.formTemplateId) : null,
        name: editForm.name,
        content: editForm.content,
        paper: editForm.paper,
        isDefault: editForm.isDefault,
        status: editForm.enabled ? 0 : 1,
        remark: editForm.remark
      })
      ElMessage.success(bt('bpm.k0136'))
      editVisible.value = false
      await loadData()
    } finally {
      saving.value = false
    }
  }

  const handleDelete = async (row: any) => {
    await deletePrintTemplateApi(row.id)
    ElMessage.success(bt('bpm.k0509'))
    await loadData()
  }

  onMounted(() => {
    loadFormTemplates()
    loadData()
  })
</script>
