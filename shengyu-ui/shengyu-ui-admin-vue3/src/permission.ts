import router, { resetRouter } from './router'
import type { RouteRecordRaw } from 'vue-router'
import { isRelogin } from '@/config/axios/service'
import { getAccessToken, removeToken } from '@/utils/auth'
import { useTitle } from '@/hooks/web/useTitle'
import { useNProgress } from '@/hooks/web/useNProgress'
import { usePageLoading } from '@/hooks/web/usePageLoading'
import { useDictStoreWithOut } from '@/store/modules/dict'
import { useUserStoreWithOut } from '@/store/modules/user'
import { usePermissionStoreWithOut } from '@/store/modules/permission'

const { start, done } = useNProgress()

const { loadStart, loadDone } = usePageLoading()

const parseURL = (
  url: string | null | undefined
): { basePath: string; paramsObject: { [key: string]: string } } => {
  // 如果输入为 null 或 undefined，返回空字符串和空对象
  if (url == null) {
    return { basePath: '', paramsObject: {} }
  }

  // 找到问号 (?) 的位置，它之前是基础路径，之后是查询参数
  const questionMarkIndex = url.indexOf('?')
  let basePath = url
  const paramsObject: { [key: string]: string } = {}

  // 如果找到了问号，说明有查询参数
  if (questionMarkIndex !== -1) {
    // 获取 basePath
    basePath = url.substring(0, questionMarkIndex)

    // 从 URL 中获取查询字符串部分
    const queryString = url.substring(questionMarkIndex + 1)

    // 使用 URLSearchParams 遍历参数
    const searchParams = new URLSearchParams(queryString)
    searchParams.forEach((value, key) => {
      // 封装进 paramsObject 对象
      paramsObject[key] = value
    })
  }

  // 返回 basePath 和 paramsObject
  return { basePath, paramsObject }
}

// 路由不重定向白名单
const whiteList = [
  '/login',
  '/social-login',
  '/auth-redirect',
  '/bind',
  '/register',
  '/oauthLogin/gitee',
  '/bpm-mobile-render'
]

// 路由加载前
router.beforeEach(async (to, from, next) => {
  // 移动端 WebView 表单渲染容器完全由宿主通过 JSBridge 注入内存态鉴权，
  // 无论 localStorage 中是否存在旧 Token，均直接放行，避免触发管理端用户信息/菜单路由拉取导致卡死或跳转登录页
  if (to.path === '/bpm-mobile-render') {
    next()
    return
  }
  if (getAccessToken()) {
    start()
    loadStart()
    if (to.path === '/login') {
      if (to.query.preview === '1') {
        next()
      } else {
        next({ path: '/' })
      }
    } else {
      const dictStore = useDictStoreWithOut()
      const userStore = useUserStoreWithOut()
      const permissionStore = usePermissionStoreWithOut()
      // 异步加载字典
      // 另外，间接 issue：https://gitee.com/yudaocode/yudao-ui-admin-vue3/issues/ID9FLI
      if (!dictStore.getIsSetDict) {
        dictStore.setDictMap().catch(() => {})
      }
      // 用户信息未设置，或路由尚未生成（预取优化场景下 isSetUser 可能为 true 但路由未生成）
      if (!userStore.getIsSetUser || permissionStore.getRouters.length === 0) {
        try {
          if (!userStore.getIsSetUser) {
            isRelogin.show = true
            await userStore.setUserInfoAction()
            isRelogin.show = false
          }
          // 后端过滤菜单（先清理旧动态路由，防止多账号/切换权限残留）
          resetRouter()
          await permissionStore.generateRoutes()
          permissionStore.getAddRouters.forEach((route) => {
            router.addRoute(route as unknown as RouteRecordRaw) // 动态添加可访问路由表
          })
        } catch (err) {
          isRelogin.show = false
          removeToken()
          done()
          loadDone()
          next(`/login?redirect=${encodeURIComponent(to.fullPath)}`)
          return
        }
        const redirectPath = (from.query.redirect as string) || to.fullPath
        // 修复刷新动态路由时扩展旧 RouteLocationNormalized 导致的匹配抖动与参数丢失
        const redirect = decodeURIComponent(redirectPath)
        const { basePath, paramsObject: query } = parseURL(redirect)
        const targetPath = basePath || '/'
        const resolved = router.resolve(targetPath)
        // 若登录后重定向的目标路由对当前用户无权限（命中 404Page），回到首页而非停留在 404/无权页面
        if (resolved.name === '404Page' && from.path === '/login') {
          next({ path: '/', replace: true })
          return
        }
        next({
          path: targetPath,
          query,
          hash: to.hash,
          replace: true
        })
      } else {
        next()
      }
    }
  } else {
    if (whiteList.indexOf(to.path) !== -1) {
      next()
    } else {
      next(`/login?redirect=${encodeURIComponent(to.fullPath)}`) // 否则全部重定向到登录页
    }
  }
})

router.afterEach((to) => {
  useTitle(to?.meta?.title as string)
  done() // 结束Progress
  loadDone()
})

router.onError(() => {
  done()
  loadDone()
})
