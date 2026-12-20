<template>
  <div class="p-4">
    <el-card shadow="never">
      <div class="mb-3 flex flex-wrap items-center gap-2">
        <el-input v-model="query.name" placeholder="应用名称" clearable style="width: 220px" @keyup.enter="handleSearch" />
        <el-button type="primary" @click="handleSearch">查询</el-button>
        <el-button type="success" @click="openCreate">新增应用</el-button>
      </div>
      <el-card shadow="never" class="mb-3" style="background: var(--el-fill-color-light)">
        <div class="flex items-start gap-3">
          <el-icon :size="22" class="mt-0.5" style="color: var(--el-color-primary)"><Link /></el-icon>
          <div class="leading-6">
            <div class="font-bold mb-1">OpenAPI 应用是什么：给外部系统开的流程操作接口（发起 / 查询 / 审批）</div>
            <div class="text-sm" style="color: var(--el-text-color-secondary)">
              典型场景：员工在公司 ERP / OA 里点「报销」，ERP 后端自动调用这里的接口，在流程引擎发起审批；审批进度、结果也能实时回查——不用两边系统来回抄数据。
            </div>
            <div class="text-sm mt-1" style="color: var(--el-text-color-secondary)">
              <b>使用步骤：</b>
              ① 下方「新增应用」拿到 AppKey / AppSecret → ② 把密钥和签名规则交给对接系统的开发同事 →
              ③ 对方系统即可调用 <span class="font-mono">/open-api/bpm/process/start</span> 等接口。
            </div>
          </div>
        </div>
        <el-collapse class="mt-2">
          <el-collapse-item title="开发对接细节：签名规则与接口清单">
            <div class="text-sm leading-6" style="color: var(--el-text-color-secondary)">
              <div>请求头携带 <span class="font-mono">X-Bpm-AppKey / X-Bpm-Timestamp / X-Bpm-Nonce / X-Bpm-Signature</span>。</div>
              <div>签名 = HMAC-SHA256(appSecret, METHOD\nPATH\nTIMESTAMP\nNONCE\nSHA256(body)) 的十六进制小写；时间戳误差 ≤ 300 秒（防重放），支持 IP 白名单与授权范围限制。</div>
              <div class="mt-1">接口（前缀 <span class="font-mono">/open-api/bpm</span>）：
                发起 <span class="font-mono">POST process/start</span>、
                查询 <span class="font-mono">GET process/get?instanceId=</span>、
                同意 <span class="font-mono">POST task/approve</span>、
                拒绝 <span class="font-mono">POST task/reject</span>。
              </div>
            </div>
          </el-collapse-item>
        </el-collapse>
      </el-card>
      <el-table v-loading="loading" :data="list" border stripe>
        <el-table-column prop="name" label="应用名称" min-width="140" show-overflow-tooltip />
        <el-table-column prop="appKey" label="AppKey" min-width="220" show-overflow-tooltip />
        <el-table-column prop="appSecret" label="AppSecret" min-width="180">
          <template #default="{ row }">
            <span class="font-mono text-xs">{{ row.appSecret }}</span>
          </template>
        </el-table-column>
        <el-table-column label="授权范围" min-width="220" show-overflow-tooltip>
          <template #default="{ row }">
            {{ scopeLabels(row.scopes) }}
          </template>
        </el-table-column>
        <el-table-column label="状态" width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 0 ? 'success' : 'info'" size="small">{{ row.status === 0 ? '启用' : '禁用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="230" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="warning" @click="handleReset(row)">重置密钥</el-button>
            <el-popconfirm title="确定删除该应用？删除后第三方将无法调用。" @confirm="handleDelete(row)">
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

    <el-dialog v-model="editVisible" :title="editForm.id ? '编辑应用' : '新增应用'" width="560px" append-to-body>
      <el-form :model="editForm" label-width="110px">
        <el-form-item label="应用名称" required>
          <el-input v-model="editForm.name" maxlength="100" />
        </el-form-item>
        <el-form-item label="授权范围">
          <div class="w-full">
            <el-checkbox-group v-model="scopeList">
              <el-checkbox v-for="s in SCOPE_OPTIONS" :key="s.value" :label="s.value">{{ s.label }}</el-checkbox>
            </el-checkbox-group>
            <div class="text-xs leading-5" style="color: var(--el-text-color-secondary)">
              只勾选该应用真正需要的操作；全部勾选等同于「不限制」。
            </div>
          </div>
        </el-form-item>
        <el-form-item label="IP 白名单">
          <el-input v-model="editForm.allowedIps" placeholder="逗号分隔，留空表示不限制" />
        </el-form-item>
        <el-form-item label="选项">
          <el-checkbox v-model="editForm.enabled">启用</el-checkbox>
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

    <el-dialog v-model="secretVisible" title="密钥信息（请妥善保存，仅展示一次）" width="520px" append-to-body>
      <el-alert type="success" :closable="false" class="mb-3" show-icon>
        <template #title>
          下一步：把 AppKey / AppSecret 交给对接系统的开发同事，配合「开发对接细节」里的签名规则即可调用流程接口。
        </template>
      </el-alert>
      <el-descriptions :column="1" border>
        <el-descriptions-item label="AppKey">{{ secretInfo.appKey }}</el-descriptions-item>
        <el-descriptions-item label="AppSecret">
          <span class="font-mono">{{ secretInfo.appSecret }}</span>
          <el-button link type="primary" size="small" class="ml-2" @click="copySecret">复制</el-button>
        </el-descriptions-item>
      </el-descriptions>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
  defineOptions({ name: 'BpmOpenApp' })
  import { reactive, ref, onMounted } from 'vue'
  import { ElMessage, ElMessageBox } from 'element-plus'
  import { Link } from '@element-plus/icons-vue'
  import {
    pageOpenAppApi,
    saveOpenAppApi,
    updateOpenAppApi,
    resetOpenAppSecretApi,
    deleteOpenAppApi
  } from '@/api/bpm/openApp'

  const loading = ref(false)
  const saving = ref(false)
  const list = ref<any[]>([])
  const total = ref(0)
  const query = reactive({ name: '', pageNo: 1, pageSize: 10 })
  const editVisible = ref(false)
  const secretVisible = ref(false)
  const secretInfo = reactive({ appKey: '', appSecret: '' })
  /** 授权范围：固定可选项，避免手工输入英文编码 */
  const SCOPE_OPTIONS = [
    { value: 'process:start', label: '发起流程' },
    { value: 'process:query', label: '查询流程' },
    { value: 'task:approve', label: '审批通过' },
    { value: 'task:reject', label: '审批驳回' }
  ]
  const scopeList = ref<string[]>([])
  const scopeLabels = (scopes?: string) => {
    if (!scopes || scopes === '*') return '不限制'
    const set = new Set(String(scopes).split(',').map((v) => v.trim()))
    return SCOPE_OPTIONS.filter((s) => set.has(s.value)).map((s) => s.label).join('、') || scopes
  }

  const editForm = reactive<any>({
    id: undefined,
    name: '',
    scopes: '*',
    allowedIps: '',
    enabled: true,
    remark: ''
  })

  const handleSearch = () => {
    query.pageNo = 1
    loadData()
  }

  const loadData = async () => {
    loading.value = true
    try {
      const res = await pageOpenAppApi({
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

  const openCreate = () => {
    Object.assign(editForm, { id: undefined, name: '', scopes: '*', allowedIps: '', enabled: true, remark: '' })
    scopeList.value = SCOPE_OPTIONS.map((s) => s.value)
    editVisible.value = true
  }

  const openEdit = (row: any) => {
    Object.assign(editForm, {
      id: row.id,
      name: row.name,
      scopes: row.scopes || '*',
      allowedIps: row.allowedIps || '',
      enabled: row.status === 0,
      remark: row.remark || ''
    })
    scopeList.value = !row.scopes || row.scopes === '*'
      ? SCOPE_OPTIONS.map((s) => s.value)
      : String(row.scopes).split(',').map((v) => v.trim()).filter(Boolean)
    editVisible.value = true
  }

  const handleSave = async () => {
    if (!editForm.name) {
      ElMessage.warning('请填写应用名称')
      return
    }
    if (!scopeList.value.length) {
      ElMessage.warning('请至少勾选一项授权范围')
      return
    }
    saving.value = true
    try {
      const payload = {
        name: editForm.name,
        scopes: scopeList.value.join(','),
        allowedIps: editForm.allowedIps,
        status: editForm.enabled ? 0 : 1,
        remark: editForm.remark
      }
      if (editForm.id) {
        await updateOpenAppApi({ id: editForm.id, ...payload })
        ElMessage.success('已更新')
      } else {
        const res = await saveOpenAppApi(payload as any)
        secretInfo.appKey = res?.appKey || ''
        secretInfo.appSecret = res?.appSecret || ''
        secretVisible.value = true
      }
      editVisible.value = false
      await loadData()
    } finally {
      saving.value = false
    }
  }

  const handleReset = async (row: any) => {
    try {
      await ElMessageBox.confirm(`确定重置「${row.name}」的密钥？旧密钥将立即失效，第三方需更换配置。`, '重置密钥', {
        type: 'warning'
      })
    } catch (e) {
      return
    }
    const res = await resetOpenAppSecretApi(row.id)
    secretInfo.appKey = row.appKey
    secretInfo.appSecret = res?.appSecret || ''
    secretVisible.value = true
    await loadData()
  }

  const handleDelete = async (row: any) => {
    await deleteOpenAppApi(row.id)
    ElMessage.success('已删除')
    await loadData()
  }

  const copySecret = async () => {
    try {
      await navigator.clipboard.writeText(secretInfo.appSecret)
      ElMessage.success('已复制')
    } catch (e) {
      ElMessage.warning('复制失败，请手动选中复制')
    }
  }

  onMounted(loadData)
</script>
