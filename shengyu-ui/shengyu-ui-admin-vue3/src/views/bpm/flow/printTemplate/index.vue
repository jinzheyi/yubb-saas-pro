<template>
  <div class="p-4">
    <el-card shadow="never" class="mb-3" style="background: var(--el-fill-color-light)">
      <div class="flex items-start gap-3">
        <el-icon :size="22" class="mt-0.5" style="color: var(--el-color-primary)"><Printer /></el-icon>
        <div class="leading-6">
          <div class="font-bold mb-1">套打模板是什么：把流程数据自动套进公司固定格式的文书里，打印或存成 PDF</div>
          <div class="text-sm" style="color: var(--el-text-color-secondary)">
            典型场景：请假、报销审批通过后，打印一张带公司抬头的《审批单》交给 HR / 财务存档——表单数据、发起人、审批记录会自动填进格式，不用手工誊写。
          </div>
          <div class="text-sm mt-1" style="color: var(--el-text-color-secondary)">
            <b>使用步骤：</b>
            ① 下方「新增套打模板」写好文书格式（用 <span class="font-mono">${字段Key}</span> 占位）→
            ② 打开任意流程详情页点「打印」→ ③ 选这个模板，浏览器打印或另存 PDF。
          </div>
        </div>
      </div>
    </el-card>
    <el-card shadow="never">
      <div class="mb-3 flex flex-wrap items-center gap-2">
        <el-input v-model="query.name" placeholder="模板名称" clearable style="width: 220px" @keyup.enter="handleSearch" />
        <el-button type="primary" @click="handleSearch">查询</el-button>
        <el-button type="success" @click="openEdit()">新增套打模板</el-button>
      </div>
      <el-table v-loading="loading" :data="list" border stripe>
        <el-table-column prop="name" label="模板名称" min-width="160" show-overflow-tooltip />
        <el-table-column prop="formTemplateId" label="关联表单模板" width="130">
          <template #default="{ row }">
            <el-tag v-if="row.formTemplateId" size="small">{{ templateName(row.formTemplateId) || `#${row.formTemplateId}` }}</el-tag>
            <el-tag v-else size="small" type="info">通用</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="paper" label="纸张" width="90" />
        <el-table-column label="默认" width="80">
          <template #default="{ row }">
            <el-tag v-if="row.isDefault" size="small" type="success">默认</el-tag>
            <span v-else>-</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 0 ? 'success' : 'info'" size="small">{{ row.status === 0 ? '启用' : '禁用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="updateTime" label="更新时间" width="170" />
        <el-table-column label="操作" width="180" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-popconfirm title="确定删除该套打模板？" @confirm="handleDelete(row)">
              <template #reference>
                <el-button link type="danger">删除</el-button>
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

    <el-dialog v-model="editVisible" :title="editForm.id ? '编辑套打模板' : '新增套打模板'" width="760px" append-to-body>
      <el-form :model="editForm" label-width="110px">
        <el-form-item label="模板名称" required>
          <el-input v-model="editForm.name" placeholder="如：出差申请单套打" maxlength="100" />
        </el-form-item>
        <el-form-item label="关联表单模板">
          <el-select
            v-model="editForm.formTemplateId"
            filterable
            clearable
            placeholder="通用模板（任意流程都可使用）"
            style="width: 100%"
            @change="onTemplateChange"
          >
            <el-option v-for="t in formTemplateOptions" :key="t.id" :label="t.name" :value="t.id" />
          </el-select>
          <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
            关联后，此模板只会出现在使用该表单的流程「打印」列表中；留空则所有流程通用。
          </div>
        </el-form-item>
        <el-form-item label="纸张">
          <el-select v-model="editForm.paper" style="width: 160px">
            <el-option value="A4" label="A4" />
            <el-option value="A5" label="A5" />
            <el-option value="letter" label="Letter" />
          </el-select>
        </el-form-item>
        <el-form-item label="选项">
          <el-checkbox v-model="editForm.isDefault">设为该表单默认套打模板</el-checkbox>
          <el-checkbox v-model="editForm.enabled">启用</el-checkbox>
        </el-form-item>
        <el-form-item label="套打模板内容" required>
          <div class="mb-2 w-full rounded" style="background: var(--el-fill-color-lighter); padding: 8px 12px">
            <div class="mb-2 flex flex-wrap items-center gap-2">
              <span class="text-xs" style="color: var(--el-text-color-secondary)"><b>点击插入变量：</b></span>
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
                先在上方选择「关联表单模板」，即可按字段插入
              </span>
            </div>
            <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
              变量写成 <span class="font-mono">${'{字段标识}'}</span>，打印时自动替换为对应内容。字段标识可在「表单设计器」字段属性中查看。
            </div>
            <el-button link type="primary" size="small" class="mt-1" @click="fillSample">填入示例模板（请假审批单）</el-button>
          </div>
          <el-input
            ref="contentRef"
            v-model="editForm.content"
            type="textarea"
            :rows="12"
            placeholder="HTML 模板，点击上方按钮即可插入变量"
          />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="editForm.remark" type="textarea" :rows="2" maxlength="500" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="editVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">保存</el-button>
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

  /** 套打可用的系统变量 */
  const SYSTEM_PRINT_VARS = [
    { key: 'processName', label: '流程名称' },
    { key: 'createBy', label: '发起人' },
    { key: 'createTime', label: '发起时间' },
    { key: 'processNo', label: '实例编号' }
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
      ElMessage.warning('请填写模板名称与套打内容')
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
      ElMessage.success('保存成功')
      editVisible.value = false
      await loadData()
    } finally {
      saving.value = false
    }
  }

  const handleDelete = async (row: any) => {
    await deletePrintTemplateApi(row.id)
    ElMessage.success('已删除')
    await loadData()
  }

  onMounted(() => {
    loadFormTemplates()
    loadData()
  })
</script>
