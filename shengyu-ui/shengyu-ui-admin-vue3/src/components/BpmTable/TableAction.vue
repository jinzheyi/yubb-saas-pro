<template>
  <div class="bpm-table-action flex flex-wrap gap-2">
    <template v-for="(action, idx) in visibleActions" :key="idx">
      <el-popconfirm
        v-if="action.popConfirm"
        :title="action.popConfirm.title || $t('bpm.k1013')"
        @confirm="action.popConfirm.confirm?.()"
      >
        <template #reference>
          <el-button link type="primary" size="small">
            {{ action.label }}
          </el-button>
        </template>
      </el-popconfirm>
      <el-button
        v-else
        link
        :type="action.color === 'error' ? 'danger' : 'primary'"
        size="small"
        @click="action.onClick?.()"
      >
        {{ action.label }}
      </el-button>
    </template>
  </div>
</template>

<script lang="ts" setup>
import { computed } from 'vue'

export interface ActionItem {
  label?: string
  onClick?: () => void
  color?: string
  ifShow?: boolean | (() => boolean)
  popConfirm?: {
    title?: string
    confirm?: () => void
  }
}

const props = defineProps<{
  actions?: ActionItem[]
}>()

const visibleActions = computed(() =>
  (props.actions || []).filter((item) => {
    if (typeof item.ifShow === 'function') return item.ifShow()
    if (typeof item.ifShow === 'boolean') return item.ifShow
    return true
  })
)
</script>
