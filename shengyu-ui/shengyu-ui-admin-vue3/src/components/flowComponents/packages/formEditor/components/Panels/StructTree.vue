<template>
  <el-dialog :model-value="modelValue" :title="$t('bpm.k1057')" width="480px" append-to-body @update:model-value="(v) => emit('update:modelValue', v)" @open="onOpen">
    <div class="mb-2 rounded border border-slate-200 bg-slate-50 px-2.5 py-1.5 text-[11px] leading-4 text-slate-500">
      {{ $t('bpm.k0179') }}
      <b>{{ $t('bpm.k0704') }}</b>{{ $t('bpm.k0731') }}<b>{{ $t('bpm.k0666') }}</b>{{ $t('bpm.k0315') }}
      <b>{{ $t('bpm.k0956') }}</b>{{ $t('bpm.k0440') }}
    </div>
    <el-input v-model="filterText" :placeholder="$t('bpm.k0710')" clearable size="small" class="mb-2" />
    <div class="struct-tree-wrap">
      <el-tree
        ref="treeRef"
        :data="treeData"
        node-key="nid"
        :props="{ label: 'label', children: 'children' }"
        default-expand-all
        draggable
        highlight-current
        :expand-on-click-node="false"
        :filter-node-method="filterNode"
        :allow-drop="allowDrop"
        @node-drop="onNodeDrop"
        @node-click="onNodeClick"
      >
        <template #default="{ data }">
          <span class="st-node" :class="{ 'is-container': data.isContainer }">
            <el-icon v-if="data.isContainer" class="st-ico"><FolderOpened /></el-icon>
            <span class="st-label" :class="{ 'is-dup': data.isDup }">{{ data.label }}</span>
            <span v-if="data.typeLabel" class="st-type">{{ data.typeLabel }}</span>
            <span v-if="data.isField && data.real?.key" class="st-key" :class="{ 'is-dup': data.isDup }">{{ data.real.key }}</span>
            <span v-else-if="data.isField" class="st-key is-empty">{{ $t('bpm.k0830') }}</span>
          </span>
        </template>
      </el-tree>
      <div v-if="!treeData.length" class="st-empty">{{ $t('bpm.k0979') }}</div>
    </div>
    <div class="st-tip">
      {{ $t('bpm.k0667') }}
    </div>
    <template #footer>
      <el-button @click="emit('update:modelValue', false)">{{ $t('bpm.k0193') }}</el-button>
    </template>
  </el-dialog>
</template>
<script setup>
  import { inject, ref, computed, watch, nextTick } from 'vue';
  import { ElMessage } from 'element-plus';
  import utils from '@/components/flowComponents/packages/utils';
  import { findFieldKeyDuplicates } from '@/components/flowComponents/packages/utils/fieldRefs.js';
import { bt } from '@/utils/bpmI18n'

  const props = defineProps({
    modelValue: { type: Boolean, default: false },
  });
  const emit = defineEmits(['update:modelValue']);

  const ER = inject('Everright');
  const state = ER.state;
  const treeRef = ref('');
  const filterText = ref('');
  // 手动刷新信号：拖拽落点直接改真实画布数组后重建树
  const tick = ref(0);

  const CONTAINER_RE = /^(grid|table|tabs|collapse|inline|subform|col|tr|td|tabsCol|collapseCol)$/;
  // 容器数组里直接放字段的容器：允许字段拖入其内部
  const FIELD_TARGET_RE = /^(subform|inline|col|td|tabsCol|collapseCol)$/;
  const TYPE_LABELS = {
    grid: '栅格布局',
    table: '表格布局',
    tabs: '选项卡布局',
    collapse: '折叠面板',
    inline: '行内布局',
    subform: '明细表',
    col: '栅格列',
    tr: '表格行',
    td: '单元格',
    divider: '分割线',
  };

  /** 节点的子节点数组（与 utils/deepTraversal 遍历口径一致） */
  const containerArray = (node) => {
    if (!node || typeof node !== 'object') return null;
    if (node.type === 'subform') return Array.isArray(node.list?.[0]) ? node.list[0] : null;
    if (node.type === 'table') return Array.isArray(node.rows) ? node.rows : null;
    if (/^(grid|tabs|collapse|inline|tr)$/.test(node.type)) return Array.isArray(node.columns) ? node.columns : null;
    if (/^(col|td|tabsCol|collapseCol)$/.test(node.type)) return Array.isArray(node.list) ? node.list : null;
    return null;
  };

  const buildNode = (real, parentArray, owner, dupSet) => {
    const arr = containerArray(real);
    const isContainer = !!arr;
    const isField = !CONTAINER_RE.test(real.type);
    let label;
    if (isField || /^(tabsCol|collapseCol|subform)$/.test(real.type)) {
      label = real.label || TYPE_LABELS[real.type] || real.type;
    } else {
      const idx = Array.isArray(parentArray) ? parentArray.indexOf(real) + 1 : '';
      label = `${TYPE_LABELS[real.type] || real.type}${idx ? ` ${idx}` : ''}`;
    }
    return {
      nid: real.id || `${real.type}_${label}`,
      real,
      parentArray,
      owner,
      label,
      isContainer,
      isField,
      type: real.type,
      typeLabel: TYPE_LABELS[real.type] || '',
      isDup: isField && !!String(real.key ?? '').trim() && dupSet.has(String(real.key ?? '').trim()),
      children: arr ? arr.map((c) => buildNode(c, arr, real, dupSet)) : [],
    };
  };

  const treeData = computed(() => {
    tick.value; // 依赖手动刷新
    const dupSet = new Set(findFieldKeyDuplicates(state).keys());
    return (state.store || []).map((n) => buildNode(n, state.store, state.store, dupSet));
  });

  const matchNode = (data, val) => {
    const hay = [data.label, data.typeLabel, data.real?.key, data.real?.type].join(' ').toLowerCase();
    if (hay.includes(val)) return true;
    return (data.children || []).some((c) => matchNode(c, val));
  };
  const filterNode = (val, data) => {
    if (!val) return true;
    return matchNode(data, String(val).toLowerCase());
  };
  watch(filterText, (v) => {
    treeRef.value?.filter?.(v);
  });

  const isAncestor = (drag, drop) => {
    const stack = [drop.real];
    while (stack.length) {
      const n = stack.pop();
      if (n === drag.real) return true;
      const arr = containerArray(n);
      if (arr) stack.push(...arr);
    }
    return false;
  };

  const allowDrop = (dragNode, dropNode, type) => {
    const drag = dragNode.data;
    const drop = dropNode.data;
    if (type === 'inner') {
      if (!drop.isContainer) return false;
      // 只允许把字段拖进「直接存放字段」的容器；容器结构（栅格/表格/Tab）仍走画布自身操作
      if (!FIELD_TARGET_RE.test(drop.real.type)) return false;
      if (!drag.isField) return false;
      return !isAncestor(drag, drop);
    }
    // before / after：仅允许同层（同一父数组内）排序，避免跨容器错位
    return drop.parentArray === drag.parentArray;
  };

  const onNodeDrop = (draggingNode, dropNode, dropType) => {
    const drag = draggingNode.data;
    const drop = dropNode.data;
    const srcList = drag.parentArray;
    if (!Array.isArray(srcList)) return;
    const oldIndex = srcList.indexOf(drag.real);
    if (oldIndex < 0) return;
    let targetList;
    let targetIndex;
    let owner;
    if (dropType === 'inner') {
      targetList = containerArray(drop.real);
      owner = drop.real;
      targetIndex = targetList.length;
    } else {
      targetList = drop.parentArray;
      owner = drop.owner;
      targetIndex = targetList.indexOf(drop.real) + (dropType === 'after' ? 1 : 0);
    }
    if (!Array.isArray(targetList)) return;
    srcList.splice(oldIndex, 1);
    if (srcList === targetList && oldIndex < targetIndex) targetIndex -= 1;
    targetIndex = Math.max(0, Math.min(targetIndex, targetList.length));
    targetList.splice(targetIndex, 0, drag.real);
    // 与画布 DragGable.handleAdd 同口径：重建 context、登记字段
    utils.addContext(drag.real, owner);
    utils.deepTraversal(drag.real, (node) => {
      if (utils.checkIsField(node)) {
        ER.addField(node);
      }
    });
    tick.value += 1;
    nextTick(() => {
      treeRef.value?.setCheckedKeys?.([]);
    });
    ElMessage.success(bt('bpm.k1056'));
  };

  const onNodeClick = (data) => {
    if (!data.real) return;
    ER.setSelection(data.real);
    nextTick(() => {
      const scrollbar = ER.canvesScrollRef?.value;
      const root = scrollbar?.$el || scrollbar;
      const el = root?.querySelector?.(`[data-er-id="${data.real.id}"]`);
      el?.scrollIntoView?.({ behavior: 'smooth', block: 'center' });
    });
  };

  const onOpen = () => {
    filterText.value = '';
    tick.value += 1;
  };
</script>
<style scoped>
  .struct-tree-wrap {
    max-height: 460px;
    overflow: auto;
    border: 1px solid var(--el-border-color-lighter);
    border-radius: 6px;
    padding: 6px;
  }
  .st-node {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    min-width: 0;
    font-size: 13px;
  }
  .st-ico {
    color: var(--el-color-primary);
    flex-shrink: 0;
  }
  .st-label {
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }
  .st-label.is-dup {
    color: var(--el-color-danger);
    font-weight: 600;
  }
  .st-type {
    flex-shrink: 0;
    font-size: 11px;
    color: var(--el-text-color-secondary);
    background: var(--el-fill-color-light);
    border-radius: 3px;
    padding: 0 4px;
  }
  .st-key {
    flex-shrink: 0;
    font-size: 11px;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
    color: var(--el-color-primary);
    background: var(--el-color-primary-light-9);
    border-radius: 3px;
    padding: 0 4px;
  }
  .st-key.is-dup {
    color: var(--el-color-danger);
    background: var(--el-color-danger-light-9);
  }
  .st-key.is-empty {
    color: var(--el-text-color-placeholder);
    background: transparent;
    border: 1px dashed var(--el-border-color);
  }
  .st-empty {
    text-align: center;
    color: var(--el-text-color-secondary);
    padding: 24px 0;
  }
  .st-tip {
    margin-top: 8px;
    font-size: 12px;
    line-height: 1.6;
    color: var(--el-text-color-secondary);
  }
</style>
