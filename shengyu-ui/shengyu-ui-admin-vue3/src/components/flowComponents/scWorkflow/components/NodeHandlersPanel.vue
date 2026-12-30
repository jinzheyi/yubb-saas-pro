<template>
  <div class="hook-list-panel">
    <div class="mb-2 flex items-center justify-between gap-2">
      <span class="inline-flex items-center gap-1 text-xs text-[var(--el-text-color-secondary)]">
        <span>{{ description }}</span>
        <FieldHelpTip :content="$t('bpm.k0730')" />
      </span>
      <div class="flex items-center gap-2 shrink-0">
        <el-dropdown trigger="click" @command="applyPreset">
          <el-button size="small" plain>{{ $t('bpm.k0374') }}</el-button>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="set_field">{{ $t('bpm.k1128') }}</el-dropdown-item>
              <el-dropdown-item command="validate_rule">{{ $t('bpm.k1139') }}</el-dropdown-item>
              <el-dropdown-item command="ds_sync">{{ $t('bpm.k0080') }}</el-dropdown-item>
              <el-dropdown-item command="ds_async">{{ $t('bpm.k0125') }}</el-dropdown-item>
              <el-dropdown-item command="webhook">{{ $t('bpm.k0394') }}</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
        <el-button type="primary" plain size="small" :icon="Plus" @click="openAdd">{{ $t('bpm.k0927') }}</el-button>
      </div>
    </div>

    <div v-if="!localList.length" class="rounded-lg border border-dashed border-[var(--el-border-color)] py-4 text-center text-xs text-[var(--el-text-color-placeholder)]">
      {{ $t('bpm.k0808') }}
    </div>

    <div v-else class="space-y-2">
      <div
        v-for="(item, idx) in localList"
        :key="idx"
        class="flex items-center justify-between gap-3 rounded-lg border border-[var(--el-border-color-lighter)] bg-[var(--el-fill-color-light)] px-3 py-2.5 transition-colors hover:border-[var(--el-color-primary-light-5)]"
      >
        <div class="min-w-0 flex-1 space-y-1">
          <div class="flex flex-wrap items-center gap-1.5">
            <span class="text-xs font-semibold text-[var(--el-text-color-secondary)]">#{{ idx + 1 }}</span>
            <el-tag size="small" type="primary" effect="light">{{ getActionLabel(item.actionCode) }}</el-tag>
            <span class="truncate text-xs font-medium text-[var(--el-text-color-primary)]">
              {{ item.label || getTargetSummary(item) }}
            </span>
            <el-tag v-if="showOnAction" size="small" type="info" effect="plain">
              {{ item.onAction === 'reject' ? '仅驳回' : item.onAction === 'all' ? $t('bpm.k0182') : '仅同意' }}
            </el-tag>
            <el-tag v-if="showSyncMode" size="small" :type="item.syncMode === 'async' ? 'warning' : 'success'" effect="plain">
              {{ item.syncMode === 'async' ? $t('bpm.k0563') : $t('bpm.k0328') }}
            </el-tag>
            <el-tag v-if="showOnError" size="small" :type="item.onError === 'ignore' ? 'info' : 'danger'" effect="plain">
              {{ item.onError === 'ignore' ? $t('bpm.k0405') : $t('bpm.k0406') }}
            </el-tag>
          </div>
          <div class="flex flex-wrap items-center gap-2 text-[11px] text-[var(--el-text-color-secondary)]">
            <span>条件：{{ getConditionSummary(item) }}</span>
            <span v-if="item.paramMappings?.length">· 入参映射 {{ item.paramMappings.length }} 项</span>
            <span v-if="getOutputCount(item) > 0">· 出参回写 {{ getOutputCount(item) }} 项</span>
          </div>
        </div>

        <div class="flex items-center gap-1 shrink-0">
          <el-button link size="small" :disabled="idx === 0" @click="moveItem(idx, -1)">↑</el-button>
          <el-button link size="small" :disabled="idx === localList.length - 1" @click="moveItem(idx, 1)">↓</el-button>
          <el-button link type="primary" size="small" @click="openEdit(idx)">{{ $t('bpm.k1422') }}</el-button>
          <el-button link type="info" size="small" @click="duplicateHook(idx)">{{ $t('bpm.k0385') }}</el-button>
          <el-button link type="danger" size="small" :icon="Delete" @click="removeHook(idx)" />
        </div>
      </div>
    </div>

    <div v-if="localList.length" class="mt-2 text-[11px] text-[var(--el-text-color-secondary)]">
      提示：所有动作执行记录与失败重试均可在「流程监控 -> 详情 -> {{ $t('bpm.k1146') }}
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
import { bt } from '@/utils/bpmI18n'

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
    { actionCode: 'set_field', actionName: bt('bpm.actionSetFieldName'), description: bt('bpm.k0169') },
    { actionCode: 'validate_rule', actionName: '规则校验拦截', description: bt('bpm.k0170') },
    { actionCode: 'datasource', actionName: '动态数据源执行', description: bt('bpm.k1306') },
    { actionCode: 'spring_bean', actionName: 'Spring Bean 内部服务', description: bt('bpm.k1304') },
    { actionCode: 'http_webhook', actionName: 'HTTP Webhook 回调', description: bt('bpm.k0691') },
    { actionCode: 'system_log', actionName: '系统审计日志', description: bt('bpm.k1158') },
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
    if (!Array.isArray(item.conditions) || item.conditions.length === 0) return bt('bpm.k0767');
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
      editingRule.value = { order: localList.value.length + 1, label: bt('bpm.k0357'), actionCode: 'set_field', syncMode: 'sync', onAction: 'approve', onError: 'block' };
    } else if (cmd === 'validate_rule') {
      editingRule.value = { order: localList.value.length + 1, label: bt('bpm.k0084'), actionCode: 'validate_rule', syncMode: 'sync', onAction: 'approve', onError: 'block' };
    } else if (cmd === 'ds_sync') {
      editingRule.value = { order: localList.value.length + 1, label: bt('bpm.k0079'), actionCode: 'datasource', syncMode: 'sync', onAction: 'approve', onError: 'block', paramMappings: [] };
    } else if (cmd === 'ds_async') {
      editingRule.value = { order: localList.value.length + 1, label: bt('bpm.k0565'), actionCode: 'datasource', syncMode: 'async', onAction: 'approve', onError: 'ignore', paramMappings: [] };
    } else if (cmd === 'webhook') {
      editingRule.value = { order: localList.value.length + 1, label: bt('bpm.k0393'), actionCode: 'http_webhook', url: 'https://', syncMode: 'async', onAction: 'all', onError: 'ignore', paramMappings: [] };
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
