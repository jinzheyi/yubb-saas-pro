<template>
  <el-dropdown trigger="click" @command="onPick">
    <span class="var-insert-trigger" :title="$t('bpm.k0703')">
      <el-icon><CirclePlus /></el-icon>
      <span>{{ $t('bpm.k0303') }}</span>
    </span>
    <template #dropdown>
      <el-dropdown-menu>
        <template v-for="(item, idx) in items" :key="idx">
          <el-dropdown-item v-if="showGroupAt(idx)" disabled class="!text-xs !text-slate-400 !font-semibold">
            {{ item.group }}
          </el-dropdown-item>
          <el-dropdown-item :command="item.value">
            <span class="flex flex-col py-0.5 leading-4">
              <span class="inline-flex items-center gap-2">
                <span>{{ item.label }}</span>
                <code class="font-mono text-xs text-slate-400">{{ item.value }}</code>
              </span>
              <span v-if="item.desc" class="mt-0.5 max-w-[280px] whitespace-normal text-[11px] text-slate-400">{{ item.desc }}</span>
            </span>
          </el-dropdown-item>
        </template>
      </el-dropdown-menu>
    </template>
  </el-dropdown>
</template>

<script setup>
  import { CirclePlus } from '@element-plus/icons-vue';

  /**
   * 变量插入下拉：items = [{ label, value, group? }]，group 变化时渲染分组标题行。
   * 「自定义输入模式下再支持系统字段选择」的统一交互件。
   */
  const props = defineProps({
    items: { type: Array, default: () => [] },
  });
  const emit = defineEmits(['insert']);

  const showGroupAt = (idx) => {
    const item = props.items[idx];
    if (!item?.group) return false;
    return idx === 0 || props.items[idx - 1]?.group !== item.group;
  };

  const onPick = (cmd) => emit('insert', cmd);
</script>

<style scoped>
  .var-insert-trigger {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 12px;
    cursor: pointer;
    color: var(--el-color-primary);
    user-select: none;
  }
</style>
