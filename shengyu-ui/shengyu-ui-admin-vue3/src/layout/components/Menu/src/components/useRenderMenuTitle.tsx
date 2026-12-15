import type { RouteMeta } from 'vue-router'
import { Icon } from '@/components/Icon'
import { useI18n } from '@/hooks/web/useI18n'

const FALLBACK_ICON_MAP: Record<string, string> = {
  '/index': 'ep:home-filled',
  '/system': 'ep:setting',
  '/system/user': 'ep:user',
  '/system/role': 'ep:key',
  '/system/dept': 'ep:office-building',
  '/system/post': 'ep:postcard',
  '/system/notice': 'ep:bell',
  '/system/dict': 'ep:collection',
  '/system/log': 'ep:notebook',
  '/system/log/operate-log': 'ep:document',
  '/system/log/login-log': 'ep:tickets',
  '/system/oauth2': 'ep:lock',
  '/system/oauth2/token': 'ep:key',
  '/system/oauth2/client': 'ep:connection',
  '/system/messages': 'ep:message',
  '/system/messages/notify-template': 'ep:chat-dot-round',
  '/system/messages/notify-message': 'ep:message-box',
  '/system/sensitive-word': 'ep:warning',
  '/system/area': 'ep:location',
  '/system/tenant-invite': 'ep:share',
  '/bpm': 'ep:connection',
  '/bpm/form': 'ep:document',
  '/bpm/group': 'ep:share',
  '/bpm/center': 'ep:tickets',
  '/bpm/monitor': 'ep:monitor',
  '/bpm/transfer-configure': 'ep:switch',
}

const resolveMenuIcon = (icon?: string, fullPath?: string): string | undefined => {
  if (icon && icon !== '#' && icon.trim() !== '') return icon
  if (!fullPath) return undefined
  if (FALLBACK_ICON_MAP[fullPath]) return FALLBACK_ICON_MAP[fullPath]
  const tail = fullPath.split('/').filter(Boolean).pop()
  if (tail && FALLBACK_ICON_MAP[`/system/${tail}`]) return FALLBACK_ICON_MAP[`/system/${tail}`]
  return undefined
}

export const useRenderMenuTitle = () => {
  const renderMenuTitle = (meta: RouteMeta, fullPath?: string) => {
    const { t } = useI18n()
    const { title = 'Please set title', icon } = meta
    const resolvedIcon = resolveMenuIcon(icon as string | undefined, fullPath)

    return resolvedIcon ? (
      <>
        <Icon icon={resolvedIcon}></Icon>
        <span class="v-menu__title overflow-hidden overflow-ellipsis whitespace-nowrap">
          {t(title as string)}
        </span>
      </>
    ) : (
      <span class="v-menu__title overflow-hidden overflow-ellipsis whitespace-nowrap">
        {t(title as string)}
      </span>
    )
  }

  return {
    renderMenuTitle
  }
}
