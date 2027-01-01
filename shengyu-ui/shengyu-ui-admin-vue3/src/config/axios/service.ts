import axios, { AxiosError, AxiosInstance, AxiosResponse, InternalAxiosRequestConfig } from 'axios'

import { ElMessage, ElMessageBox, ElNotification } from 'element-plus'
import qs from 'qs'
import { config } from '@/config/axios/config'
import {
  getAccessToken,
  getRefreshToken,
  getTenantId,
  removeToken,
  setToken
} from '@/utils/auth'
import errorCode from './errorCode'

import { resetRouter } from '@/router'
import { CACHE_KEY, deleteUserCache, useCache } from '@/hooks/web/useCache'
import { ApiEncrypt } from '@/utils/encrypt'

const tenantEnable = import.meta.env.VITE_APP_TENANT_ENABLE
const { result_code, base_url, request_timeout } = config
const { wsCache } = useCache()

// 需要忽略的提示。忽略后，自动 Promise.reject('error')
const ignoreMsgs = [
  '无效的刷新令牌', // 刷新令牌被删除时，不用提示
  '刷新令牌已过期' // 使用刷新令牌，刷新获取新的访问令牌时，结果因为过期失败，此时需要忽略。否则，会导致继续 401，无法跳转到登出界面
]
// 是否显示重新登录
export const isRelogin = { show: false }
// Axios 无感知刷新令牌，参考 https://www.dashingdog.cn/article/11 与 https://segmentfault.com/a/1190000020210980 实现
// 请求队列（存储 resolve/reject 以便刷新失败时统一拒绝对列请求，防止用旧令牌重放死循环）
let requestList: Array<{ resolve: (val?: any) => void; reject: (err: any) => void }> = []
// 是否正在刷新中
let isRefreshToken = false
// 请求白名单，无须 token 的接口
const whiteList: string[] = ['/login', '/refresh-token']

// 创建axios实例
const service: AxiosInstance = axios.create({
  baseURL: base_url, // api 的 base_url
  timeout: request_timeout, // 请求超时时间
  withCredentials: false, // 禁用 Cookie 等信息
  // 自定义参数序列化函数
  paramsSerializer: (params) => {
    return qs.stringify(params, { allowDots: true })
  }
})

// request拦截器
service.interceptors.request.use(
  (config: InternalAxiosRequestConfig) => {
    // 当 URL 显式以平台接口前缀（如 /platform-api）开头时，置空 baseURL 避免拼出 /admin-api/platform-api/...
    const platformPrefix = import.meta.env.VITE_PLATFORM_API_URL || '/platform-api'
    if (config.url && config.url.startsWith(platformPrefix)) {
      config.baseURL = ''
    }
    // 是否需要设置 token（isToken === true 表示跳过携带 Authorization）
    let isToken = (config!.headers || {}).isToken === false
    whiteList.some((v) => {
      if (config.url && config.url.indexOf(v) > -1) {
        return (isToken = true)
      }
    })
    if (getAccessToken() && !isToken) {
      config.headers.Authorization = 'Bearer ' + getAccessToken() // 让每个请求携带自定义token
    }
    config.headers['Accept-Language'] = wsCache.get(CACHE_KEY.LANG) || 'zh-CN'
    // 设置租户
    if (tenantEnable && tenantEnable === 'true') {
      const tenantId = getTenantId()
      if (tenantId) config.headers['tenant-id'] = tenantId
    }
    // 移动端 WebView 表单容器内存态鉴权与同源 apiBaseUrl 覆盖（不污染 localStorage）
    const mobileAuth = typeof window !== 'undefined' ? (window as any).__BPM_MOBILE_AUTH__ : null
    if (mobileAuth) {
      if (
        mobileAuth.apiBaseUrl &&
        config.url &&
        !config.url.startsWith('http://') &&
        !config.url.startsWith('https://') &&
        !config.url.startsWith(platformPrefix)
      ) {
        config.baseURL = mobileAuth.apiBaseUrl
      }
      if (!isToken && mobileAuth.accessToken) {
        config.headers.Authorization = 'Bearer ' + mobileAuth.accessToken
      }
      if (mobileAuth.tenantId) {
        config.headers['tenant-id'] = String(mobileAuth.tenantId)
      }
    }
    const method = config.method?.toUpperCase()
    // 防止 GET 请求缓存
    if (method === 'GET') {
      config.headers['Cache-Control'] = 'no-cache'
      config.headers['Pragma'] = 'no-cache'
    }
    // 自定义参数序列化函数
    else if (method === 'POST') {
      const contentType = config.headers['Content-Type'] || config.headers['content-type']
      if (contentType === 'application/x-www-form-urlencoded') {
        if (config.data && typeof config.data !== 'string') {
          config.data = qs.stringify(config.data)
        }
      }
    }
    // 是否 API 加密
    if ((config!.headers || {}).isEncrypt) {
      try {
        // 加密请求数据
        if (config.data) {
          config.data = ApiEncrypt.encryptRequest(config.data)
          // 设置加密标识头
          config.headers[ApiEncrypt.getEncryptHeader()] = 'true'
        }
      } catch (error) {
        console.error('请求数据加密失败:', error)
        throw error
      }
    }
    return config
  },
  (error: AxiosError) => {
    // Do something with request error
    console.log(error) // for debug
    return Promise.reject(error)
  }
)

// response 拦截器
service.interceptors.response.use(
  async (response: AxiosResponse<any>) => {
    let { data } = response
    const config = response.config
    if (!data) {
      // 返回“[HTTP]请求没有返回值”;
      throw new Error()
    }

    // 检查是否需要解密响应数据
    const encryptHeader = ApiEncrypt.getEncryptHeader()
    const isEncryptResponse =
      response.headers[encryptHeader] === 'true' ||
      response.headers[encryptHeader.toLowerCase()] === 'true'
    if (isEncryptResponse && typeof data === 'string') {
      try {
        // 解密响应数据
        data = ApiEncrypt.decryptResponse(data)
      } catch (error) {
        console.error('响应数据解密失败:', error)
        throw new Error('响应数据解密失败: ' + (error as Error).message)
      }
    }

    const { t } = useI18n()
    // 未设置状态码则默认成功状态
    // 二进制数据则直接返回，例如说 Excel 导出
    if (
      response.request.responseType === 'blob' ||
      response.request.responseType === 'arraybuffer'
    ) {
      // 注意：如果导出的响应为 json，说明可能失败了，不直接返回进行下载
      if (response.data.type !== 'application/json') {
        return response.data
      }
      data = await new Response(response.data).json()
    }
    const code = data.code || result_code
    // 获取错误信息
    const msg = data.msg || errorCode[code] || errorCode['default']
    if (ignoreMsgs.indexOf(msg) !== -1) {
      // 如果是忽略的错误码，直接返回 msg 异常
      return Promise.reject(msg)
    } else if (code === 401) {
      const mobileAuth = typeof window !== 'undefined' ? (window as any).__BPM_MOBILE_AUTH__ : null
      if (mobileAuth) {
        try {
          ;(window as any).BpmFormBridge?.postMessage?.(
            JSON.stringify({ type: 'authError', status: 401, message: msg })
          )
        } catch {}
        return Promise.reject(new Error(msg || '登录状态已过期'))
      }
      // 如果未认证，并且未进行刷新令牌，说明可能是访问令牌过期了
      if (!isRefreshToken) {
        // 1. 如果获取不到刷新令牌，则直接执行登出操作，避免锁死 isRefreshToken
        if (!getRefreshToken()) {
          return handleAuthorized()
        }
        isRefreshToken = true
        // 2. 进行刷新访问令牌
        try {
          const refreshTokenRes = await refreshToken()
          const refreshBody = refreshTokenRes.data
          if (!refreshBody || refreshBody.code !== 200 || !refreshBody.data?.accessToken) {
            throw new Error(refreshBody?.msg || '刷新令牌已过期')
          }
          // 2.1 刷新成功，则回放队列的请求 + 当前请求
          setToken(refreshBody.data)
          config.headers!.Authorization = 'Bearer ' + getAccessToken()
          requestList.forEach(({ resolve }) => {
            resolve()
          })
          requestList = []
          return service(config)
        } catch (e) {
          // 2.2 刷新失败，拒绝队列中等待的请求，防止携带旧令牌重放形成 401 循环
          requestList.forEach(({ reject }) => {
            reject(e)
          })
          requestList = []
          return handleAuthorized()
        } finally {
          requestList = []
          isRefreshToken = false
        }
      } else {
        // 添加到队列，等待刷新获取到新的令牌
        return new Promise((resolve, reject) => {
          requestList.push({
            resolve: () => {
              config.headers!.Authorization = 'Bearer ' + getAccessToken()
              resolve(service(config))
            },
            reject
          })
        })
      }
    } else if (code === 500) {
      ElMessage.error(t('sys.api.errMsg500'))
      return Promise.reject(new Error(msg))
    } else if (code === 901) {
      ElMessage.error({
        offset: 300,
        dangerouslyUseHTMLString: true,
        message:
          '<div>' +
          t('sys.api.errMsg901') +
          '</div>' +
          '<div> &nbsp; </div>' +
          '<div>' +
          t('sys.api.demoGuideUrl') +
          '</div>' +
          '<div> &nbsp; </div>' +
          '<div>' +
          t('sys.api.demoGuideSetup') +
          '</div>'
      })
      return Promise.reject(new Error(msg))
    } else if (code !== 200) {
      ElNotification.error({ title: msg })
      return Promise.reject('error')
    } else {
      return data
    }
  },
  (error: AxiosError) => {
    console.log('err' + error) // for debug
    // 移动端 WebView 内遇 HTTP 401 时同样上报 authError 给 Flutter 宿主静默刷新 Token
    if (error.response?.status === 401 && (window as any).__BPM_MOBILE_AUTH__) {
      try {
        const bridge = (window as any).BpmFormBridge
        if (bridge && typeof bridge.postMessage === 'function') {
          bridge.postMessage(JSON.stringify({ type: 'authError', code: 401 }))
        }
      } catch {}
    }
    let { message } = error
    const { t } = useI18n()
    if (message === 'Network Error') {
      message = t('sys.api.errorMessage')
    } else if (message.includes('timeout')) {
      message = t('sys.api.apiTimeoutMessage')
    } else if (message.includes('Request failed with status code')) {
      message = t('sys.api.apiRequestFailed') + message.substr(message.length - 3)
    }
    ElMessage.error(message)
    return Promise.reject(error)
  }
)

const refreshToken = async () => {
  axios.defaults.headers.common['tenant-id'] = getTenantId()
  return await axios.post(base_url + '/system/auth/refresh-token?refreshToken=' + getRefreshToken())
}
const handleAuthorized = () => {
  const { t } = useI18n()
  if (!isRelogin.show) {
    // 如果已经到登录页面则不进行弹窗提示，仍拒绝 Promise 防止调用方解构 undefined 报错
    if (window.location.href.includes('login')) {
      return Promise.reject(t('sys.api.timeoutMessage'))
    }
    isRelogin.show = true
    ElMessageBox.confirm(t('sys.api.timeoutMessage'), t('common.confirmTitle'), {
      showCancelButton: false,
      closeOnClickModal: false,
      showClose: false,
      closeOnPressEscape: false,
      confirmButtonText: t('login.relogin'),
      type: 'warning'
    }).then(() => {
      resetRouter() // 重置静态路由表
      deleteUserCache() // 删除用户缓存
      removeToken()
      isRelogin.show = false
      // 干掉token后再走一次路由让它过router.beforeEach的校验
      window.location.href = window.location.href
    })
  }
  return Promise.reject(t('sys.api.timeoutMessage'))
}
export { service }
