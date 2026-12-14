<!-- eslint-disable vue/no-mutating-props -->
<template>
  <div class="category-item" :class="{ 'is-child': level > 0 }">
    <div class="category-content">
      <div class="group_list">
        <div class="group_header flex flex-pack-justify items-center px-4">
          <div class="group_header_title">
            <span class="category-name">
              <template v-if="!item.editor">
                <!-- 下级显示：上级名称-下级名称 -->
                {{ displayName }}
              </template>
              <template v-else>
                <el-input v-model="item.categoryName" v-autoFocus placeholder="请输入流程组名称" @blur="$emit('edit-save', item)" />
              </template>
            </span>
          </div>
          <div class="group_header_nameOperate">
            <el-tooltip effect="dark" content="添加子分类" placement="top">
              <el-button link @click="$emit('add-classify', item)" :icon="PlusSquareOutlined"/>
            </el-tooltip>
            <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-mage--edit" @click="$emit('edit-start', item)" />
            <el-tooltip effect="dark" content="删除" placement="top">
              <LeIcon class="text-lg ml-2 text-rose-700 cursor-pointer" icon-class="icon-processInfo-iconoir--trash" @click="$emit('delete', item)" />
            </el-tooltip>
          </div>
        </div>
        <div class="group_body">
          <draggable
            v-model="item.processList"
            v-bind="dragOptions"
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
              <li class="group_item">
                <el-row :gutter="8">
                  <el-col :span="5" :xs="7">
                    <div class="flex items-center h-[36px]">
                      <LeIcon class="group_itemIcon text-[1.6rem]" :icon-class="`${flowIconPrefix}${element.processIcon}`" />
                      <div class="truncate pr-2">
                        <div class="group_itemNameWrapper flex items-center">
                          <div class="group_itemName">
                            <span :title="element.processName">{{ element.processName }}</span>
                          </div>
                        </div>
                        <div class="group_itemIntro" :title="element.title">
                          {{ element.title }}
                        </div>
                      </div>
                    </div>
                  </el-col>
                  <el-col :span="15" :xs="9">
                    <div class="flex items-center" style="height: 36px">
                      <div class="flex-1">
                        <el-tag size="small" round>V{{ element.processVersion }}</el-tag>
                        <el-tag v-if="element.processType === 'child'" type="warning" round class="ml-1" size="small">子流程</el-tag>
                        <el-tag v-if="element.processType === 'business'" type="success" round class="ml-1" size="small">业务流程</el-tag>
                        <el-tag v-if="element.processState === 0" type="danger" round class="ml-1" size="small">已停用</el-tag>
                      </div>
                      <div class="flex-1 mobile:hidden group_processKey">{{ element.processKey }}</div>
                    </div>
                  </el-col>
                  <el-col :span="4" :xs="8">
                    <div class="group_itemOperations flex flex-pack-end items-center pr-1" style="height: 36px">
                      <div class="ml-2" @click="$emit('history', element)" v-if="element.processVersion > 1">
                        <el-tooltip effect="dark" content="版本控制" placement="top">
                          <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-hugeicons--git-merge" />
                        </el-tooltip>
                      </div>

                      <div class="ml-2" @click="$emit('update', element)">
                        <el-tooltip effect="dark" content="编辑" placement="top">
                          <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-mage--edit" />
                        </el-tooltip>
                      </div>

                      <div class="ml-2" @click="$emit('copy', element)">
                        <el-tooltip content="复制" placement="top" effect="dark">
                          <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-lucide--copy" />
                        </el-tooltip>
                      </div>

                      <div class="ml-2" @click="exportModelJson(element)">
                        <el-tooltip content="导出模型JSON" placement="top" effect="dark">
                          <el-icon class="text-lg text-icon-color cursor-pointer"><Download /></el-icon>
                        </el-tooltip>
                      </div>

                      <div v-if="element.processState === 1" class="ml-2" @click="$emit('enabled', element, 0)">
                        <el-tooltip effect="dark" content="禁用" placement="top">
                          <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-solar--forbidden-circle-broken" />
                        </el-tooltip>
                      </div>

                      <div v-if="element.processState === 0" class="ml-2" @click="$emit('enabled', element, 1)">
                        <el-tooltip effect="dark" content="启用" placement="top">
                          <LeIcon class="text-lg text-icon-color cursor-pointer" icon-class="icon-processInfo-heroicons--lock-open" />
                        </el-tooltip>
                      </div>

                      <div class="ml-2" @click="$emit('stop', element)">
                        <el-tooltip content="删除" placement="top" effect="dark">
                          <LeIcon class="text-lg text-rose-700 cursor-pointer" icon-class="icon-processInfo-iconoir--trash" />
                        </el-tooltip>
                      </div>
                    </div>
                  </el-col>
                </el-row>
              </li>
            </template>
          </draggable>
        </div>
      </div>

      <!-- 递归渲染子分类 -->
      <draggable
        v-if="item.children && item.children.length > 0"
        v-model="item.children"
        :animation="200"
        :group="`children-${item.categoryId}`"
        :disabled="false"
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
            @add-classify="(data) => $emit('add-classify', data)"
            @edit-start="(data) => $emit('edit-start', data)"
            @edit-save="(data) => $emit('edit-save', data)"
            @delete="(data) => $emit('delete', data)"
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
  import { ref, h, computed } from 'vue';
  import { Plus as PlusSquareOutlined, Download } from '@element-plus/icons-vue';
import processApi from '@/api/bpm/process';
import { ElMessage } from 'element-plus';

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
  }>(), {
    level: 0,
    isLast: false,
    parentName: '',
  });

  defineEmits([
    'add-classify',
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
    ElMessage.success('模型 JSON 已导出');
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
    background: #c8ebfb;
  }

  .category-item {
    position: relative;

    &.is-child {
      margin-left: 32px;

      // 横向连接线：从竖线延伸到卡片左边缘
      &::before {
        content: '';
        position: absolute;
        left: -32px;
        top: 27px; // group_header 高度 54px 的垂直中心
        width: 32px;
        height: 0;
        border-top: 1px dashed #bcc8d8;
      }

      // 子分类卡片：蓝色左条 + 浅蓝 header + 小阴影
      & > .category-content > .group_list {
        box-shadow: 0 1px 4px rgba(0, 0, 0, 0.06);

        .group_header {
          background-color: var(--el-color-primary-light-9);
          border-left: 3px solid var(--el-color-primary);
          padding-left: calc(1rem - 3px);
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

  // 用 border-left 代替 ::before，天然连续无断裂
  .children-container {
    position: relative;
    margin-top: 8px;
    border-left: 1px dashed #bcc8d8;
  }

  .category-name {
    font-weight: 500;
    font-size: 15px;
  }

  .group_list {
    border-radius: 4px;
    margin-bottom: 12px;
    box-shadow: var(--el-box-shadow-lighter);
    background-color: var(--el-bg-color);

    .group_header {
      height: 54px;
      font-size: 16px;
      line-height: 24px;
      background-color: var(--el-fill-color-light);

      &_title {
        position: relative;
        font-family: PingFangSC-Medium;
        display: flex;
        align-items: center;
        &.disabled {
          color: var(--el-text-color-disabled);
        }
      }
      &_nameOperate {
        cursor: pointer;
        display: flex;
        align-items: center;
      }
    }

    .group_body,
    .group_list_ul {
      box-sizing: border-box;
      padding: 0;
    }
    .group_item {
      padding: 0 12px;
      border-bottom: 1px solid var(--el-border-color-lighter);
      &:last-child {
        border-bottom: none;
      }
      &:not(.group_item-disabled):hover {
        background-color: var(--el-fill-color-lighter);
      }
      .group_itemIcon {
        flex-shrink: 0;
        margin-right: 8px;
        border-radius: 50%;
        overflow: hidden;
      }
      .group_itemLeft {
        padding-right: 8px;
      }
      .group_itemOperations {
        .le-icon {
          flex-shrink: 0;
        }
      }
      .group_itemIntro {
        font-size: 12px;
        color: var(--el-text-color-secondary);
        text-overflow: ellipsis;
        overflow: hidden;
        white-space: nowrap;
        line-height: 16px;
        font-family: PingFangSC-Regular;
      }
      .group_itemNameWrapper {
        justify-content: flex-start;
      }
      .group_itemName {
        max-width: 418px;
        font-size: 13px;
        text-overflow: ellipsis;
        overflow: hidden;
        white-space: nowrap;
        line-height: 18px;
        font-weight: 500;
        font-family: PingFangSC-Medium;
      }
      .group_processKey {
        font-size: 12px;
        color: var(--el-text-color-secondary);
      }
    }
  }
</style>
