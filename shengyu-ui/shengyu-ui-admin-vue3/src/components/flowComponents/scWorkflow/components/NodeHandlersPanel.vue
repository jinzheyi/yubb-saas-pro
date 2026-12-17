<template>
  <div class="hook-list-panel">
    <div class="mb-2 flex items-center justify-between gap-2">
      <span class="inline-flex items-center gap-1 text-xs text-slate-500">
        <span>{{ description }}</span>
        <FieldHelpTip content="支持多情况条件分流、免代码表单赋值/规则校验、动态数据源、内部业务服务及 Webhook 回调，并支持在线沙箱试算。" />
      </span>
      <div class="flex items-center gap-2 shrink-0">
        <el-dropdown trigger="click" @command="applyPreset">
          <el-button size="small" plain>场景模板</el-button>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="set_field">表单字段赋值（免代码状态回写）</el-dropdown-item>
              <el-dropdown-item command="validate_rule">规则校验拦截（免代码防呆校验）</el-dropdown-item>
              <el-dropdown-item command="ds_sync">业务台账同步（数据源 · 失败阻断）</el-dropdown-item>
              <el-dropdown-item command="ds_async">余额/额度异步核销（数据源 · 异步补偿）</el-dropdown-item>
              <el-dropdown-item command="webhook">外部系统通知（HTTP Webhook）</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
        <el-button type="primary" plain size="small" :icon="Plus" @click="openAdd">添加动作</el-button>
      </div>
    </div>

    <div v-if="!localList.length" class="rounded-lg border border-dashed border-slate-200 py-4 text-center text-xs text-slate-400">
      暂未配置动作，点击右上角「添加动作」或选择「场景模板」快速开始
    </div>

    <div v-else class="space-y-2">
      <div
        v-for="(item, idx) in localList"
        :key="idx"
        class="flex items-center justify-between gap-3 rounded-lg border border-slate-200 bg-slate-50/70 px-3 py-2.5 transition-colors hover:border-indigo-200"
      >
        <div class="min-w-0 flex-1 space-y-1">
          <div class="flex flex-wrap items-center gap-1.5">
            <span class="text-xs font-semibold text-slate-500">#{{ idx + 1 }}</span>
            <el-tag size="small" type="primary" effect="light">{{ getActionLabel(item.actionCode) }}</el-tag>
            <span class="truncate text-xs font-medium text-slate-800">
              {{ item.label || getTargetSummary(item) }}
            </span>
            <el-tag v-if="showOnAction" size="small" type="info" effect="plain">
              {{ item.onAction === 'reject' ? '仅驳回' : item.onAction === 'all' ? '全部操作' : '仅同意' }}
            </el-tag>
            <el-tag v-if="showSyncMode" size="small" :type="item.syncMode === 'async' ? 'warning' : 'success'" effect="plain">
              {{ item.syncMode === 'async' ? '异步补偿' : '同步事务' }}
            </el-tag>
            <el-tag v-if="showOnError" size="small" :type="item.onError === 'ignore' ? 'info' : 'danger'" effect="plain">
              {{ item.onError === 'ignore' ? '失败忽略' : '失败阻断' }}
            </el-tag>
          </div>
          <div class="flex flex-wrap items-center gap-2 text-[11px] text-slate-500">
            <span>条件：{{ getConditionSummary(item) }}</span>
            <span v-if="item.paramMappings?.length">· 入参映射 {{ item.paramMappings.length }} 项</span>
            <span v-if="getOutputCount(item) > 0">· 出参回写 {{ getOutputCount(item) }} 项</span>
          </div>
        </div>

        <div class="flex items-center gap-1 shrink-0">
          <el-button link size="small" :disabled="idx === 0" @click="moveItem(idx, -1)">↑</el-button>
          <el-button link size="small" :disabled="idx === localList.length - 1" @click="moveItem(idx, 1)">↓</el-button>
          <el-button link type="primary" size="small" @click="openEdit(idx)">配置 / 试算</el-button>
          <el-button link type="info" size="small" @click="duplicateHook(idx)">复制</el-button>
          <el-button link type="danger" size="small" :icon="Delete" @click="removeHook(idx)" />
        </div>
      </div>
    </div>

    <div v-if="localList.length" class="mt-2 text-[11px] text-slate-400">
      提示：所有动作执行记录与失败重试均可在「流程监控 -> 详情 -> 触发器审计日志」中查看与一键补偿。
    </div>

    <HandlerRuleDialog
      v-model="dialogVisible"
      :rule-data="editingRule"
      :form-structure="formStructure"
      :action-options="actionOptions"
      :data-source-options="dataSourceOptions"
      :bean-options="beanOptions"
      :show-sync-mode="showSyncMode"
      :show-on-action="showOnAction"
      :show-on-error="showOnError"
      @confirm="onDialogConfirm"
    />
  </div>
</template>

<script setup lang="ts">
  import { computed, onMounted, ref } from 'vue';
  import { Delete, Plus } from '@element-plus/icons-vue';
  import { defHttp } from '@/config/axios/defHttpCompat';
  import bpmDataSourceApi from '@/api/bpm/datasource';
  import FieldHelpTip from './FieldHelpTip.vue';
  import HandlerRuleDialog from './HandlerRuleDialog.vue';

  const props = withDefaults(
    defineProps<{
      modelValue: any[];
      description?: string;
      formStructure?: Record<string, any>;
      showSyncMode?: boolean;
      showOnAction?: boolean;
      showOnError?: boolean;
    }>(),
    {
      modelValue: () => [],
      description: '',
      formStructure: () => ({}),
      showSyncMode: false,
      showOnAction: false,
      showOnError: true,
    }
  );

  const emit = defineEmits(['update:modelValue']);

  const actionOptions = ref<any[]>([
    { actionCode: 'set_field', actionName: '表单字段赋值', description: '免代码回写表单/流程变量' },
    { actionCode: 'validate_rule', actionName: '规则校验拦截', description: '免代码条件校验与错误提示' },
    { actionCode: 'datasource', actionName: '动态数据源执行', description: '调用已注册 SQL/HTTP/Bean 数据源' },
    { actionCode: 'spring_bean', actionName: 'Spring Bean 内部服务', description: '调用内部业务服务方法' },
    { actionCode: 'http_webhook', actionName: 'HTTP Webhook 回调', description: '推送通知至外部 HTTP 接口' },
    { actionCode: 'system_log', actionName: '系统审计日志', description: '记录审计日志' },
  ]);
  const dataSourceOptions = ref<any[]>([]);
  const beanOptions = ref<any[]>([]);

  const dialogVisible = ref(false);
  const editingIndex = ref<number>(-1);
  const editingRule = ref<Record<string, any> | null>(null);

  const localList = computed({
    get: () => props.modelValue || [],
    set: (val) => emit('update:modelValue', val),
  });

  const getActionLabel = (code: string) => {
    const found = actionOptions.value.find((a) => a.actionCode === code);
    return found ? found.actionName : code;
  };

  const getTargetSummary = (item: any) => {
    if (item.actionCode === 'set_field') {
      const cnt = item.fieldAssignments?.length || 0;
      return `赋值 ${cnt} 个字段`;
    }
    if (item.actionCode === 'validate_rule') {
      return item.errorMessage || '规则校验';
    }
    if (item.actionCode === 'datasource') return item.dsCode ? `数据源: ${item.dsCode}` : '未选数据源';
    if (item.actionCode === 'spring_bean') return item.beanName ? `${item.beanName}#${item.methodName || 'execute'}` : '未选服务';
    if (item.actionCode === 'http_webhook') return item.url || '未填 Webhook URL';
    return item.actionCode;
  };

  const OP_TEXT_MAP: Record<string, string> = {
    eq: '等于',
    ne: '不等于',
    gt: '大于',
    gte: '大于等于',
    lt: '小于',
    lte: '小于等于',
    contains: '包含',
    in: '属于',
    not_in: '不属于',
    empty: '为空',
    not_empty: '不为空',
  };

  const getConditionSummary = (item: any) => {
    if (!Array.isArray(item.conditions) || item.conditions.length === 0) return '无条件始终生效';
    const joiner = item.conditionLogic === 'OR' ? ' 或 ' : ' 且 ';
    return item.conditions
      .map((c: any) => {
        const opText = OP_TEXT_MAP[c.op] || c.op;
        if (c.op === 'empty' || c.op === 'not_empty') return `${c.field} ${opText}`;
        const right = c.valueType === 'field' ? `[字段] ${c.value ?? ''}` : (c.value ?? '');
        return `${c.field} ${opText} ${right}`;
      })
      .join(joiner);
  };

  const getOutputCount = (item: any) => {
    if (Array.isArray(item.outputMapping)) return item.outputMapping.length;
    if (item.outputMapping && typeof item.outputMapping === 'object') return Object.keys(item.outputMapping).length;
    return 0;
  };

  const openAdd = () => {
    editingIndex.value = -1;
    editingRule.value = {
      order: localList.value.length + 1,
      actionCode: 'set_field',
      syncMode: 'sync',
      onAction: 'approve',
      onError: 'block',
    };
    dialogVisible.value = true;
  };

  const openEdit = (idx: number) => {
    editingIndex.value = idx;
    editingRule.value = localList.value[idx];
    dialogVisible.value = true;
  };

  const onDialogConfirm = (payload: any) => {
    const next = [...localList.value];
    if (editingIndex.value >= 0) {
      next[editingIndex.value] = payload;
    } else {
      next.push(payload);
    }
    next.forEach((r, i) => (r.order = i + 1));
    emit('update:modelValue', next);
  };

  const applyPreset = (cmd: string) => {
    editingIndex.value = -1;
    if (cmd === 'set_field') {
      editingRule.value = { order: localList.value.length + 1, label: '回写审批状态', actionCode: 'set_field', syncMode: 'sync', onAction: 'approve', onError: 'block' };
    } else if (cmd === 'validate_rule') {
      editingRule.value = { order: localList.value.length + 1, label: '业务防呆校验', actionCode: 'validate_rule', syncMode: 'sync', onAction: 'approve', onError: 'block' };
    } else if (cmd === 'ds_sync') {
      editingRule.value = { order: localList.value.length + 1, label: '业务台账同步', actionCode: 'datasource', syncMode: 'sync', onAction: 'approve', onError: 'block', paramMappings: [] };
    } else if (cmd === 'ds_async') {
      editingRule.value = { order: localList.value.length + 1, label: '异步额度核销', actionCode: 'datasource', syncMode: 'async', onAction: 'approve', onError: 'ignore', paramMappings: [] };
    } else if (cmd === 'webhook') {
      editingRule.value = { order: localList.value.length + 1, label: '外部系统回调', actionCode: 'http_webhook', url: 'https://', syncMode: 'async', onAction: 'all', onError: 'ignore', paramMappings: [] };
    }
    dialogVisible.value = true;
  };

  const moveItem = (idx: number, delta: number) => {
    const target = idx + delta;
    if (target < 0 || target >= localList.value.length) return;
    const next = [...localList.value];
    [next[idx], next[target]] = [next[target], next[idx]];
    next.forEach((r, i) => (r.order = i + 1));
    emit('update:modelValue', next);
  };

  const removeHook = (idx: number) => {
    const next = [...localList.value];
    next.splice(idx, 1);
    emit('update:modelValue', next);
  };

  const duplicateHook = (idx: number) => {
    const next = [...localList.value];
    const cloned = JSON.parse(JSON.stringify(next[idx]));
    if (cloned.label) cloned.label = `${cloned.label} (副本)`;
    next.splice(idx + 1, 0, cloned);
    next.forEach((r, i) => (r.order = i + 1));
    emit('update:modelValue', next);
  };

  onMounted(async () => {
    try {
      const [actions, dsList, beans]: any = await Promise.all([
        defHttp.get({ url: '/bpm/trigger/actions' }).catch(() => []),
        bpmDataSourceApi.simpleList().catch(() => []),
        defHttp.get({ url: '/bpm/trigger/beans' }).catch(() => []),
      ]);
      if (Array.isArray(actions) && actions.length) {
        actionOptions.value = actions;
      }
      dataSourceOptions.value = Array.isArray(dsList) ? dsList : [];
      beanOptions.value = Array.isArray(beans) ? beans : [];
    } catch {
      // 保留默认选项
    }
  });
</script>
