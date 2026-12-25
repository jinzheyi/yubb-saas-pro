import router from '@/router'
import { i18n } from '@/plugins/vueI18n'
import { useLocaleStoreWithOut } from '@/store/modules/locale'
import { useDictStoreWithOut } from '@/store/modules/dict'
import { useUserStoreWithOut } from '@/store/modules/user'
import { usePermissionStoreWithOut } from '@/store/modules/permission'
import { useTagsViewStoreWithOut } from '@/store/modules/tagsView'
import { CACHE_KEY, useCache } from '@/hooks/web/useCache'
import { getAccessToken } from '@/utils/auth'
import { setHtmlPageLang } from '@/plugins/vueI18n/helper'
import zhCN from '@/locales/zh-CN'
import en from '@/locales/en'

const localeMessages: Record<LocaleType, Record<string, any>> = {
  'zh-CN': zhCN,
  en
}

const setI18nLanguage = (locale: LocaleType) => {
  const localeStore = useLocaleStoreWithOut()
  const globalI18n = i18n.global as any
  if (typeof globalI18n.locale === 'string') {
    globalI18n.locale = locale
  } else if (globalI18n.locale && 'value' in globalI18n.locale) {
    globalI18n.locale.value = locale
  }
  localeStore.setCurrentLocale({
    lang: locale
  })
  setHtmlPageLang(locale)
}

/**
 * 收集路由树中所有 path/name -> meta.title 映射，用于切换语言后同步刷新已打开的标签页标题
 */
const collectRouteTitles = (
  routes: any[],
  parentPath = '',
  titleMap: Record<string, string> = {}
): Record<string, string> => {
  for (const r of routes || []) {
    const rawPath = String(r.path || '')
    const fullPath = rawPath.startsWith('/')
      ? rawPath
      : `${parentPath.replace(/\/$/, '')}/${rawPath}`.replace(/\/+/g, '/')
    if (r.meta?.title) {
      titleMap[fullPath] = r.meta.title
      if (r.name) {
        titleMap[`name:${String(r.name)}`] = r.meta.title
      }
    }
    if (Array.isArray(r.children) && r.children.length > 0) {
      collectRouteTitles(r.children, fullPath, titleMap)
    }
  }
  return titleMap
}

/**
 * 切换语言后联动刷新服务端动态元数据（动态菜单树、字典缓存、标签页标题）
 */
const refreshServerI18nMetadata = async () => {
  if (!getAccessToken()) {
    return
  }
  const { wsCache } = useCache()
  const dictStore = useDictStoreWithOut()
  const userStore = useUserStoreWithOut()
  const permissionStore = usePermissionStoreWithOut()
  const tagsViewStore = useTagsViewStoreWithOut()

  try {
    await Promise.all([dictStore.resetDict(), userStore.setUserInfoAction(true)])
    await permissionStore.generateRoutes()
    const titleMap = collectRouteTitles(permissionStore.getRouters)
    for (const record of router.getRoutes()) {
      const nextTitle =
        (record.name && titleMap[`name:${String(record.name)}`]) || titleMap[record.path]
      if (nextTitle && record.meta) {
        record.meta.title = nextTitle
      }
    }
    for (const view of tagsViewStore.getVisitedViews) {
      const nextTitle =
        (view.name && titleMap[`name:${String(view.name)}`]) || titleMap[view.path]
      if (nextTitle && view.meta) {
        view.meta.title = nextTitle
      }
    }
    const currentView = tagsViewStore.getVisitedViews.find(
      (v) => v.path === window.location.pathname
    )
    const appTitle = i18n.global.t('common.appTitle') as string
    if (document) {
      document.title = currentView?.meta?.title
        ? `${appTitle} - ${currentView.meta.title}`
        : appTitle
    }
  } catch (e) {
    console.warn('[useLocale] refreshServerI18nMetadata failed:', e)
  }
}

export const useLocale = () => {
  const changeLocale = async (locale: LocaleType) => {
    const globalI18n = i18n.global
    const messages = localeMessages[locale]
    if (messages) {
      globalI18n.setLocaleMessage(locale, messages)
    }
    setI18nLanguage(locale)
    await refreshServerI18nMetadata()
  }

  return {
    changeLocale
  }
}
