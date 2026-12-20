<template>
  <div class="ai-model-config-page">
    <el-card shadow="never" class="mb-4">
      <div class="flex flex-wrap items-center justify-between gap-3">
        <div>
          <div class="text-base font-semibold text-slate-800">AI 模型配置</div>
          <div class="mt-1 text-xs text-slate-500">
            独立于流程引擎维护外接大模型（OpenAI 兼容接口），供流程 AI 审单等能力调用；引用处统一使用「主配置」，未设置时取最早启用的配置。
          </div>
        </div>
        <el-button type="primary" @click="openForm()">新增模型配置</el-button>
      </div>
    </el-card>

    <el-card shadow="never">
      <el-table v-loading="loading" :data="list" border style="width: 100%">
        <el-table-column prop="name" label="配置名称" min-width="150" show-overflow-tooltip>
          <template #default="{ row }">
            <el-tag v-if="row.isMaster" type="danger" size="small" class="mr-1">主配置</el-tag>
            <span>{{ row.name }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="model" label="模型名称" min-width="140" show-overflow-tooltip />
        <el-table-column prop="baseUrl" label="接口地址" min-width="220" show-overflow-tooltip />
        <el-table-column label="API Key" width="130">
          <template #default="{ row }">
            <el-tag v-if="row.apiKeyConfigured" type="success" size="small">{{ row.apiKey || '已配置' }}</el-tag>
            <el-tag v-else type="info" size="small">未配置</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="90">
          <template #default="{ row }">
            <el-tag :type="row.enabled ? 'success' : 'info'" size="small">{{ row.enabled ? '启用' : '停用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="温度 / 超时" width="120">
          <template #default="{ row }">{{ row.temperature ?? '-' }} / {{ row.timeoutSeconds ?? '-' }}s</template>
        </el-table-column>
        <el-table-column label="操作" width="290" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" :loading="testingId === row.id" @click="handleTest(row)">测试连接</el-button>
            <el-button
              v-if="!row.isMaster"
              link
              type="warning"
              :disabled="!row.enabled"
              @click="handleSetMaster(row)"
            >
              设为主配置
            </el-button>
            <el-button link type="primary" @click="openForm(row)">编辑</el-button>
            <el-button link type="danger" @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
        <template #empty>
          <el-empty description="暂未配置外接大模型，点击右上角新增" :image-size="72" />
        </template>
      </el-table>
    </el-card>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑 AI 模型配置' : '新增 AI 模型配置'" width="640px" destroy-on-close>
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
        <el-form-item label="配置名称" prop="name">
          <el-input v-model="form.name" placeholder="如：通义千问生产环境" maxlength="100" />
        </el-form-item>
        <el-form-item label="接口地址" prop="baseUrl">
          <el-input v-model="form.baseUrl" placeholder="如：https://api.deepseek.com/v1 或 https://dashscope.aliyuncs.com/compatible-mode/v1" />
        </el-form-item>
        <el-form-item label="API Key" prop="apiKey">
          <el-input
            v-model="form.apiKey"
            type="password"
            show-password
            :placeholder="form.id ? '留空表示保持原 API Key 不变' : '本地 Ollama 等无需鉴权的模型可留空'"
          />
        </el-form-item>
        <el-form-item label="模型名称" prop="model">
          <el-input v-model="form.model" placeholder="如：deepseek-chat / qwen-plus" />
        </el-form-item>
        <el-form-item label="提供方">
          <el-select v-model="form.provider" style="width: 100%">
            <el-option value="openai_compatible" label="OpenAI 兼容接口（DeepSeek / 通义千问 / Moonshot / Ollama 等）" />
          </el-select>
        </el-form-item>
        <div class="grid grid-cols-3 gap-3">
          <el-form-item label="温度" label-width="70px">
            <el-input-number v-model="form.temperature" :min="0" :max="2" :step="0.1" style="width: 100%" />
          </el-form-item>
          <el-form-item label="最大 token" label-width="90px">
            <el-input-number v-model="form.maxTokens" :min="1" :max="8192" :step="128" style="width: 100%" />
          </el-form-item>
          <el-form-item label="超时(秒)" label-width="90px">
            <el-input-number v-model="form.timeoutSeconds" :min="1" :max="120" style="width: 100%" />
          </el-form-item>
        </div>
        <el-form-item label="启用状态">
          <el-switch v-model="form.enabled" active-text="启用" inactive-text="停用" />
        </el-form-item>
        <el-form-item label="系统提示词">
          <el-input
            v-model="form.systemPrompt"
            type="textarea"
            :rows="3"
            maxlength="4000"
            placeholder="可选：留空使用流程 AI 审单内置提示词"
          />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" maxlength="500" placeholder="可选" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script lang="ts" setup>
  import { ref, reactive, onMounted } from 'vue';
  import { ElMessage, ElMessageBox } from 'element-plus';
  import {
    deleteAiModelConfig,
    listAiModelConfig,
    saveAiModelConfig,
    setAiModelConfigMaster,
    testAiModelConfig,
  } from '@/api/system/aiModelConfig';

  defineOptions({ name: 'SystemAiModelConfig' });

  const loading = ref(false);
  const saving = ref(false);
  const testingId = ref<number | null>(null);
  const list = ref<any[]>([]);
  const dialogVisible = ref(false);
  const formRef = ref<any>(null);

  const defaultForm = () => ({
    id: undefined as number | undefined,
    name: '',
    provider: 'openai_compatible',
    baseUrl: '',
    apiKey: '',
    model: '',
    temperature: 0.2,
    maxTokens: 1024,
    timeoutSeconds: 30,
    enabled: true,
    systemPrompt: '',
    remark: '',
  });
  const form = reactive<any>(defaultForm());
  const rules = {
    name: [{ required: true, message: '请输入配置名称', trigger: 'blur' }],
    baseUrl: [{ required: true, message: '请输入接口地址', trigger: 'blur' }],
    model: [{ required: true, message: '请输入模型名称', trigger: 'blur' }],
  };

  const loadList = async () => {
    loading.value = true;
    try {
      const res: any = await listAiModelConfig();
      list.value = Array.isArray(res) ? res : [];
    } finally {
      loading.value = false;
    }
  };

  const openForm = (row?: any) => {
    Object.assign(form, defaultForm());
    if (row) {
      Object.assign(form, {
        id: row.id,
        name: row.name,
        provider: row.provider || 'openai_compatible',
        baseUrl: row.baseUrl,
        apiKey: '',
        model: row.model,
        temperature: row.temperature ?? 0.2,
        maxTokens: row.maxTokens ?? 1024,
        timeoutSeconds: row.timeoutSeconds ?? 30,
        enabled: row.enabled !== false,
        systemPrompt: row.systemPrompt || '',
        remark: row.remark || '',
      });
    }
    dialogVisible.value = true;
  };

  const handleSave = async () => {
    await formRef.value?.validate();
    saving.value = true;
    try {
      await saveAiModelConfig({ ...form });
      ElMessage.success('保存成功');
      dialogVisible.value = false;
      await loadList();
    } finally {
      saving.value = false;
    }
  };

  const handleTest = async (row: any) => {
    testingId.value = row.id;
    try {
      const res: any = await testAiModelConfig(row.id);
      if (res?.success) {
        ElMessage.success(`连接成功（模型：${res.model || row.model}，耗时 ${res.totalTimeMs ?? '-'} ms）`);
        if (res.content) {
          ElMessageBox.alert(res.content, '模型返回内容', { confirmButtonText: '知道了' }).catch(() => {});
        }
      } else {
        ElMessage.error(res?.message || '连接失败');
      }
    } finally {
      testingId.value = null;
    }
  };

  const handleSetMaster = async (row: any) => {
    await ElMessageBox.confirm(
      `确认将「${row.name}」设为主配置？所有引用处将统一使用该配置。`,
      '设置主配置',
      { type: 'warning' },
    );
    await setAiModelConfigMaster(row.id);
    ElMessage.success('已设为主配置');
    await loadList();
  };

  const handleDelete = async (row: any) => {
    await ElMessageBox.confirm(`确认删除模型配置「${row.name}」？`, '提示', { type: 'warning' });
    await deleteAiModelConfig(row.id);
    ElMessage.success('已删除');
    await loadList();
  };

  onMounted(loadList);
</script>
