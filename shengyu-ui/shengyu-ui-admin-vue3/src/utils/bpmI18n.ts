import { i18n } from '@/plugins/vueI18n'

/**
 * 响应式 BPM 国际化翻译函数：
 * - 可在 <script setup>、computed、render/TSX、普通 .ts 配置及工具函数中安全调用
 * - 通过读取 i18n.global.locale.value 建立 Vue 响应式依赖，切换语言时自动更新
 * - 若传入的 text 已是普通文案（无匹配 key），原样返回
 */
export const bt = (key: string, named?: Record<string, unknown>): string => {
  const g = i18n?.global as any
  if (!g) return key
  // Touch reactive locale ref so computed/render functions re-run on language switch
  const _loc = typeof g.locale === 'string' ? g.locale : g.locale?.value
  void _loc
  if (typeof g.te === 'function' && !g.te(key)) {
    return key
  }
  return named ? g.t(key, named) : g.t(key)
}

/**
 * 若值为 bpm.* 或 ui.* 国际化 key，则自动翻译；否则原样返回。
 * 用于 BasicTable / 列配置 / 表单 schema 的响应式标题渲染。
 */
export const translateIfKey = (val: unknown): any => {
  if (typeof val !== 'string') return val
  if (val.startsWith('bpm.') || val.startsWith('ui.') || val.startsWith('common.')) {
    return bt(val)
  }
  return val
}
