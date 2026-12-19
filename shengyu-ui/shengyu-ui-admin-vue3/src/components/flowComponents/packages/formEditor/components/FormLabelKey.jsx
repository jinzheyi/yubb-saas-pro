import { defineComponent, inject, computed } from 'vue'
import hooks from '@/components/flowComponents/packages/hooks'
import { findFieldKeyDuplicates } from '@/components/flowComponents/packages/utils/fieldRefs.js'

/**
 * 画布字段标题（借鉴 form-create designer 3.6.0 FormLabel）：
 * - 常态显示字段标题；
 * - Ctrl/Cmd + 点击切换显示字段标识（key），便于配置条件分支 / 联动时取值；
 * - 标识在全画布重复时标红预警（复用字段 Key 查重能力）。
 */
export default defineComponent({
  name: 'FormLabelKey',
  props: {
    node: { type: Object, default: () => ({}) },
  },
  setup(props) {
    const ER = inject('Everright')
    const { state } = hooks.useTarget()

    const dupKeySet = computed(() => new Set(findFieldKeyDuplicates(state).keys()))
    const isDup = computed(() => {
      const key = String(props.node?.key ?? '').trim()
      return !!key && dupKeySet.value.has(key)
    })
    // Ctrl/Cmd+点击字段的切换状态由 Selection（遮罩层）统一维护：state.showKeyIds
    const showing = computed(() => {
      try {
        return state.showKeyIds?.has?.(props.node?.id) || false
      } catch (e) {
        return false
      }
    })

    return () => {
      const node = props.node || {}
      const key = String(node.key ?? '').trim()
      const show = showing.value
      const textStyle = show
        ? {
            fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace',
            fontSize: '12px',
            fontWeight: 600,
            color: isDup.value ? '#ef4444' : '#6366f1',
            background: isDup.value ? 'rgba(239,68,68,.1)' : 'rgba(99,102,241,.08)',
            padding: '1px 6px',
            borderRadius: '4px',
          }
        : {}
      const text = show ? key || '(未设置标识)' : node.label ?? ''
      const tip = show
        ? `字段标识：${key || '未设置'}（Ctrl+点击切回标题）`
        : `${node.label ?? ''}（Ctrl+点击查看字段标识）`
      return (
        <span
          class="ER-label-key"
          style={{ cursor: 'pointer', ...textStyle }}
          title={tip}
        >
          {text}
        </span>
      )
    }
  },
})
