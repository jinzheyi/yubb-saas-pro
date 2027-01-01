<!-- eslint-disable vue/no-mutating-props -->
<template>
  <div v-if="shouldRenderCategory" class="category-item" :class="{ 'is-child': level > 0 }">
    <div class="category-content">
      <div class="group_list">
        <div class="group_header flex items-center justify-between px-4">
          <div class="group_header_title" @click="!item.editor && (collapsed = !collapsed)">
            <span class="group_drag_handle" :title="$t('bpm.k0676')" @click.stop>
              <svg viewBox="0 0 16 16" width="14" height="14" fill="currentColor">
                <circle cx="5" cy="3.5" r="1.2" />
                <circle cx="11" cy="3.5" r="1.2" />
                <circle cx="5" cy="8" r="1.2" />
                <circle cx="11" cy="8" r="1.2" />
                <circle cx="5" cy="12.5" r="1.2" />
                <circle cx="11" cy="12.5" r="1.2" />
              </svg>
            </span>
            <el-icon class="group_collapse_icon" :class="{ 'is-collapsed': collapsed }">
              <ArrowDown />
            </el-icon>
            <span class="category-name">
              <template v-if="!item.editor">
                {{ displayName }}
              </template>
              <template v-else>
                <el-input
                  v-model="item.categoryName"
                  v-autoFocus
                  size="small"
                  :placeholder="$t('bpm.k1246')"
                  @click.stop
                  @blur="$emit('edit-save', item)"
                  @keyup.enter="($event.target as HTMLElement)?.blur()"
                />
              </template>
            </span>
            <span class="group_count_pill">{{ $t('bpm.processCountPill', { count: visibleProcessList.length }) }}</span>
          </div>

          <div class="group_header_nameOperate">
            <el-tooltip effect="dark" :content="$t('bpm.k0933')" placement="top">
              <button type="button" class="header-op-btn" @click.stop="$emit('add-classify', item)">
                <el-icon><Plus /></el-icon>
              </button>
            </el-tooltip>
            <el-tooltip effect="dark" :content="$t('bpm.k1426')" placement="top">
              <button type="button" class="header-op-btn" @click.stop="$emit('edit-start', item)">
                <LeIcon class="text-base" icon-class="icon-processInfo-mage--edit" />
              </button>
            </el-tooltip>
            <el-tooltip effect="dark" :content="$t('bpm.k0224')" placement="top">
              <button type="button" class="header-op-btn is-danger" @click.stop="$emit('delete', item)">
                <LeIcon class="text-base" icon-class="icon-processInfo-iconoir--trash" />
              </button>
            </el-tooltip>
            <el-tooltip effect="dark" :content="$t('bpm.k0217')" placement="top">
              <button type="button" class="header-op-btn" @click.stop="$emit('admin', item)">
                <el-icon><User /></el-icon>
              </button>
            </el-tooltip>
          </div>
        </div>

        <div v-show="!collapsed" class="group_body">
          <draggable
            v-if="visibleProcessList.length > 0"
            v-model="item.processList"
            v-bind="effectiveDragOptions"
            group="categoryId"
            tag="ul"
            class="group_list_ul"
            :component-data="{
              type: 'transition-group',
              name: !drag ? 'flip-list' : null,
            }"
            item-key="processId"
            @update:model-value="$emit('process-sort-change')"
            @start="drag = true"
            @end="drag = false"
          >
            <template #item="{ element }">
              <li
                v-show="matchesFilter(element)"
                class="group_item"
                :class="{ 'group_item-disabled': element.processState === 0 }"
              >
                <div class="process-row">
                  <!-- 左侧：图标 + 名称 + 说明 -->
                  <div class="process-row__main">
                    <div class="process-icon-box" :class="getTypeClass(element)">
                      <LeIcon class="process-icon-glyph" :icon-class="`${flowIconPrefix}${element.processIcon}`" />
                    </div>
                    <div class="process-info">
                      <div class="process-name" :title="element.processName">
                        {{ element.processName }}
                        <el-tag v-if="element.isPreset" size="small" type="warning" effect="plain" class="ml-1.5">
                          官方示例
                        </el-tag>
                      </div>
                      <div class="process-intro" :title="element.title || $t('bpm.k0800')">
                        {{ element.title || $t('bpm.k0800') }}
                      </div>
                    </div>
                  </div>

                  <!-- 中左：类型 + 版本 + 启用状态 -->
                  <div class="process-row__meta">
                    <span class="type-pill" :class="getTypeClass(element)">
                      {{ getTypeLabel(element.processType) }}
                    </span>
                    <span class="version-pill">V{{ element.processVersion }}</span>
                    <span class="status-pill" :class="element.processState === 0 ? 'is-off' : 'is-on'">
                      <span class="status-dot"></span>
                      {{ element.processState === 0 ? $t('bpm.k0508') : $t('bpm.k0348') }}
                    </span>
                  </div>

                  <!-- 中右：流程 Key（点击复制） -->
                  <div class="process-row__key">
                    <el-tooltip effect="dark" :content="$t('bpm.k0953')" placement="top">
                      <button type="button" class="key-pill" @click="copyProcessKey(element.processKey)">
                        <span class="key-text">{{ element.processKey }}</span>
                        <el-icon class="key-copy-icon"><DocumentCopy /></el-icon>
                      </button>
                    </el-tooltip>
                  </div>

                  <!-- 右侧：设计流程主按钮 + 辅助操作 -->
                  <div class="process-row__ops">
                    <el-tooltip
                      :disabled="!element.isPreset"
                      effect="dark"
                      content="官方示例只读，请点击克隆按钮创建可编辑副本"
                      placement="top"
                    >
                      <el-button
                        type="primary"
                        plain
                        size="small"
                        class="design-btn"
                        :disabled="Boolean(element.isPreset)"
                        @click="$emit('update', element)"
                      >
                        {{ $t('bpm.k1165') }}
                      </el-button>
                    </el-tooltip>

                    <div class="ops-icon-group">
                      <el-tooltip v-if="element.processVersion > 1" effect="dark" :content="$t('bpm.k0962')" placement="top">
                        <button type="button" class="op-icon-btn" @click="$emit('history', element)">
                          <LeIcon icon-class="icon-processInfo-hugeicons--git-merge" />
                        </button>
                      </el-tooltip>

                      <el-tooltip effect="dark" :content="$t('bpm.k0391')" placement="top">
                        <button type="button" class="op-icon-btn" @click="$emit('copy', element)">
                          <LeIcon icon-class="icon-processInfo-lucide--copy" />
                        </button>
                      </el-tooltip>

                      <el-tooltip effect="dark" :content="$t('bpm.k0489')" placement="top">
                        <button type="button" class="op-icon-btn" @click="exportModelJson(element)">
                          <el-icon><Download /></el-icon>
                        </button>
                      </el-tooltip>

                      <el-tooltip
                        v-if="!element.isPreset && element.processState === 1"
                        effect="dark"
                        :content="$t('bpm.k0152')"
                        placement="top"
                      >
                        <button type="button" class="op-icon-btn" @click="$emit('enabled', element, 0)">
                          <LeIcon icon-class="icon-processInfo-solar--forbidden-circle-broken" />
                        </button>
                      </el-tooltip>

                      <el-tooltip
                        v-if="!element.isPreset && element.processState === 0"
                        effect="dark"
                        :content="$t('bpm.k0350')"
                        placement="top"
                      >
                        <button type="button" class="op-icon-btn is-success" @click="$emit('enabled', element, 1)">
                          <LeIcon icon-class="icon-processInfo-heroicons--lock-open" />
                        </button>
                      </el-tooltip>

                      <el-tooltip v-if="!element.isPreset" effect="dark" :content="$t('bpm.k0230')" placement="top">
                        <button type="button" class="op-icon-btn is-danger" @click="$emit('stop', element)">
                          <LeIcon icon-class="icon-processInfo-iconoir--trash" />
                        </button>
                      </el-tooltip>
                    </div>
                  </div>
                </div>
              </li>
            </template>
          </draggable>
          <div v-else class="group-empty-hint">
            {{ $t('bpm.k1176') }}
          </div>
        </div>
      </div>

      <!-- 递归渲染子分类 -->
      <draggable
        v-if="!collapsed && item.children && item.children.length > 0"
        v-model="item.children"
        :animation="200"
        :group="`children-${item.categoryId}`"
        :disabled="isFiltered"
        ghost-class="ghost"
        handle=".group_header"
        item-key="categoryId"
        class="children-container"
        @update:model-value="$emit('process-sort-change')"
      >
        <template #item="{ element: child, index }">
          <CategoryItem
            :item="child"
            :level="level + 1"
            :is-last="index === item.children.length - 1"
            :parent-name="displayName"
            :drag-options="dragOptions"
            :flow-icon-prefix="flowIconPrefix"
            :filter-type="filterType"
            :filter-state="filterState"
            @add-classify="(data) => $emit('add-classify', data)"
            @edit-start="(data) => $emit('edit-start', data)"
            @edit-save="(data) => $emit('edit-save', data)"
            @delete="(data) => $emit('delete', data)"
            @admin="(data) => $emit('admin', data)"
            @process-sort-change="$emit('process-sort-change')"
            @history="(data) => $emit('history', data)"
            @update="(data) => $emit('update', data)"
            @copy="(data) => $emit('copy', data)"
            @enabled="(data, state) => $emit('enabled', data, state)"
            @stop="(data) => $emit('stop', data)"
          />
        </template>
      </draggable>
    </div>
  </div>
</template>

<script lang="tsx" setup>
  import Draggable from 'vuedraggable';
  import { ref, computed } from 'vue';
  import { ArrowDown, DocumentCopy, Download, Plus, User } from '@element-plus/icons-vue';
  import processApi from '@/api/bpm/process';
  import { ElMessage } from 'element-plus';
import { bt } from '@/utils/bpmI18n'

  defineOptions({
    name: 'CategoryItem',
  });

  const props = withDefaults(defineProps<{
    item: any;
    level?: number;
    isLast?: boolean;
    parentName?: string;
    dragOptions: any;
    flowIconPrefix: string;
    filterType?: string;
    filterState?: string;
  }>(), {
    level: 0,
    isLast: false,
    parentName: '',
    filterType: 'all',
    filterState: 'all',
  });

  defineEmits([
    'add-classify',
    'admin',
    'edit-start',
    'edit-save',
    'delete',
    'process-sort-change',
    'history',
    'update',
    'copy',
    'enabled',
    'stop',
  ]);

  const drag = ref(false);
  const collapsed = ref(false);

  const isFiltered = computed(() => props.filterType !== 'all' || props.filterState !== 'all');

  const effectiveDragOptions = computed(() => ({
    ...props.dragOptions,
    disabled: Boolean(props.dragOptions?.disabled || isFiltered.value),
  }));

  const normalizeType = (type?: string) => {
    if (type === 'child') return 'child';
    if (type === 'business') return 'business';
    return 'main';
  };

  const matchesFilter = (element: any) => {
    if (props.filterType !== 'all' && normalizeType(element.processType) !== props.filterType) {
      return false;
    }
    if (props.filterState !== 'all') {
      const targetState = props.filterState === 'enabled' ? 1 : 0;
      const actualState = element.processState === 0 ? 0 : 1;
      if (actualState !== targetState) return false;
    }
    return true;
  };

  const visibleProcessList = computed(() => {
    const list = props.item?.processList || [];
    return list.filter(matchesFilter);
  });

  const hasMatchingChildren = (node: any): boolean => {
    const list = node?.processList || [];
    if (list.some(matchesFilter)) return true;
    const children = node?.children || [];
    return children.some((c: any) => hasMatchingChildren(c));
  };

  const shouldRenderCategory = computed(() => {
    if (!isFiltered.value) return true;
    return hasMatchingChildren(props.item);
  });

  const getTypeLabel = (type?: string) => {
    const normalized = normalizeType(type);
    if (normalized === 'child') return bt('bpm.k0187');
    if (normalized === 'business') return bt('bpm.k0083');
    return bt('bpm.k1081');
  };

  const getTypeClass = (element: any) => {
    if (element.processState === 0) return 'is-disabled';
    const normalized = normalizeType(element.processType);
    if (normalized === 'child') return 'is-child';
    if (normalized === 'business') return 'is-business';
    return 'is-main';
  };

  const copyProcessKey = async (key: string) => {
    if (!key) return;
    try {
      await navigator.clipboard.writeText(key);
      ElMessage.success(`已复制流程 Key：${key}`);
    } catch {
      ElMessage.info(`流程 Key：${key}`);
    }
  };

  const exportModelJson = async (element: any) => {
    try {
      const detail = await processApi.processDetailApi(element.processId);
      const blob = new Blob([JSON.stringify(detail, null, 2)], { type: 'application/json;charset=utf-8' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${element.processName || element.processKey || 'bpm-model'}.json`;
      a.click();
      URL.revokeObjectURL(url);
      ElMessage.success(bt('bpm.k0859'));
    } catch (e) {
      console.error(e);
    }
  };

  // 计算显示名称：下级显示 "上级名称-下级名称"
  const displayName = computed(() => {
    if (props.level === 0 || !props.parentName) {
      return props.item.categoryName;
    }
    return `${props.parentName}-${props.item.categoryName}`;
  });
</script>

<style scoped lang="scss">
  .ghost {
    opacity: 0.5;
    background: var(--el-color-primary-light-9);
  }

  .category-item {
    position: relative;

    &.is-child {
      margin-left: 28px;

      &::before {
        content: '';
        position: absolute;
        left: -28px;
        top: 25px;
        width: 28px;
        height: 0;
        border-top: 1px dashed var(--el-border-color);
      }

      & > .category-content > .group_list {
        .group_header {
          background: linear-gradient(90deg, var(--el-color-primary-light-9) 0%, var(--el-fill-color-light) 100%);
          border-left: 3px solid var(--el-color-primary);
          padding-left: calc(16px - 3px);
        }
      }

      .category-name {
        font-size: 14px;
      }
    }
  }

  .category-content {
    flex: 1;
    min-width: 0;
  }

  .children-container {
    position: relative;
    margin-top: 8px;
    border-left: 1px dashed var(--el-border-color);
  }

  .category-name {
    font-weight: 600;
    font-size: 15px;
    color: var(--el-text-color-primary);
  }

  .group_list {
    border-radius: 12px;
    margin-bottom: 14px;
    border: 1px solid var(--el-border-color-lighter);
    box-shadow: var(--el-box-shadow-lighter);
    background-color: var(--el-bg-color);
    overflow: hidden;

    .group_header {
      height: 50px;
      padding: 0 18px;
      background-color: var(--el-fill-color-light);
      border-bottom: 1px solid var(--el-border-color-lighter);
      user-select: none;

      &_title {
        display: flex;
        align-items: center;
        gap: 8px;
        cursor: pointer;
        min-width: 0;
      }

      &_nameOperate {
        display: flex;
        align-items: center;
        gap: 4px;
      }
    }

    .group_drag_handle {
      display: inline-flex;
      align-items: center;
      color: var(--el-text-color-placeholder);
      cursor: grab;
      padding: 2px;

      &:hover {
        color: var(--el-text-color-regular);
      }
    }

    .group_collapse_icon {
      font-size: 13px;
      color: var(--el-text-color-secondary);
      transition: transform 180ms ease;

      &.is-collapsed {
        transform: rotate(-90deg);
      }
    }

    .group_count_pill {
      display: inline-flex;
      align-items: center;
      padding: 2px 8px;
      border-radius: 999px;
      font-size: 11.5px;
      font-weight: 500;
      color: var(--el-text-color-secondary);
      background-color: var(--el-fill-color);
    }

    .header-op-btn {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 28px;
      height: 28px;
      border: none;
      border-radius: 7px;
      background: transparent;
      color: var(--el-text-color-secondary);
      cursor: pointer;
      transition: background-color 150ms ease, color 150ms ease;

      &:hover {
        background-color: var(--el-fill-color-darker);
        color: var(--el-text-color-primary);
      }

      &.is-danger:hover {
        background-color: var(--el-color-danger-light-9);
        color: var(--el-color-danger);
      }
    }

    .group_body {
      padding: 0;
    }

    .group_list_ul {
      list-style: none;
      margin: 0;
      padding: 0;
      box-sizing: border-box;
    }

    .group_item {
      list-style: none;
      margin: 0;
      padding: 13px 18px;
      border-bottom: 1px solid var(--el-border-color-lighter);
      transition: background-color 150ms ease;

      &:last-child {
        border-bottom: none;
      }

      &:hover {
        background-color: var(--el-fill-color-light);
      }

      &.group_item-disabled {
        opacity: 0.72;
      }
    }
  }

  .process-row {
    display: grid;
    grid-template-columns: minmax(220px, 1.8fr) minmax(210px, 1.3fr) minmax(130px, 1fr) auto;
    align-items: center;
    gap: 16px;

    &__main {
      display: flex;
      align-items: center;
      gap: 12px;
      min-width: 0;
    }

    &__meta {
      display: flex;
      align-items: center;
      flex-wrap: wrap;
      gap: 8px;
    }

    &__key {
      display: flex;
      align-items: center;
    }

    &__ops {
      display: flex;
      align-items: center;
      justify-content: flex-end;
      gap: 10px;
    }
  }

  .process-icon-box {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 38px;
    height: 38px;
    border-radius: 10px;
    flex-shrink: 0;

    .process-icon-glyph {
      font-size: 20px;
    }

    &.is-main {
      background: var(--el-color-primary-light-9);
      color: var(--el-color-primary);
    }

    &.is-business {
      background: var(--el-color-success-light-9);
      color: var(--el-color-success);
    }

    &.is-child {
      background: var(--el-color-warning-light-9);
      color: var(--el-color-warning);
    }

    &.is-disabled {
      background: var(--el-fill-color-light);
      color: var(--el-text-color-placeholder);
    }
  }

  .process-info {
    min-width: 0;
    flex: 1;
  }

  .process-name {
    font-size: 14px;
    font-weight: 600;
    color: var(--el-text-color-primary);
    line-height: 20px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .process-intro {
    font-size: 12px;
    color: var(--el-text-color-secondary);
    line-height: 17px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .type-pill {
    display: inline-flex;
    align-items: center;
    padding: 2px 9px;
    border-radius: 999px;
    font-size: 12px;
    font-weight: 500;

    &.is-main {
      background: var(--el-color-primary-light-9);
      color: var(--el-color-primary);
    }

    &.is-business {
      background: var(--el-color-success-light-9);
      color: var(--el-color-success);
    }

    &.is-child {
      background: var(--el-color-warning-light-9);
      color: var(--el-color-warning);
    }

    &.is-disabled {
      background: var(--el-fill-color-light);
      color: var(--el-text-color-secondary);
    }
  }

  .version-pill {
    display: inline-flex;
    align-items: center;
    padding: 2px 8px;
    border-radius: 6px;
    font-size: 11.5px;
    font-weight: 600;
    font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    background: var(--el-fill-color-light);
    color: var(--el-text-color-regular);
  }

  .status-pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    font-size: 12px;
    font-weight: 500;

    .status-dot {
      width: 6px;
      height: 6px;
      border-radius: 50%;
    }

    &.is-on {
      color: var(--el-color-success);

      .status-dot {
        background: var(--el-color-success);
      }
    }

    &.is-off {
      color: var(--el-color-danger);

      .status-dot {
        background: var(--el-color-danger);
      }
    }
  }

  .key-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 10px;
    border: 1px solid var(--el-border-color);
    border-radius: 6px;
    background: var(--el-fill-color-light);
    color: var(--el-text-color-regular);
    font-size: 12px;
    font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    cursor: pointer;
    transition: border-color 150ms ease, background-color 150ms ease, color 150ms ease;

    .key-copy-icon {
      font-size: 12px;
      opacity: 0.55;
    }

    &:hover {
      border-color: var(--el-color-primary-light-5);
      background: var(--el-color-primary-light-9);
      color: var(--el-color-primary);

      .key-copy-icon {
        opacity: 1;
      }
    }
  }

  .design-btn {
    font-weight: 500;
    border-radius: 7px;
  }

  .ops-icon-group {
    display: flex;
    align-items: center;
    gap: 2px;
  }

  .op-icon-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    border: none;
    border-radius: 6px;
    background: transparent;
    color: var(--el-text-color-secondary);
    font-size: 15px;
    cursor: pointer;
    transition: background-color 150ms ease, color 150ms ease;

    &:hover {
      background: var(--el-fill-color);
      color: var(--el-text-color-primary);
    }

    &.is-success:hover {
      background: var(--el-color-success-light-9);
      color: var(--el-color-success);
    }

    &.is-danger:hover {
      background: var(--el-color-danger-light-9);
      color: var(--el-color-danger);
    }
  }

  .group-empty-hint {
    padding: 20px 18px;
    font-size: 12.5px;
    color: var(--el-text-color-placeholder);
    text-align: center;
  }

  @media (max-width: 960px) {
    .process-row {
      grid-template-columns: 1fr;
      gap: 10px;

      &__ops {
        justify-content: flex-start;
      }
    }
  }
</style>
