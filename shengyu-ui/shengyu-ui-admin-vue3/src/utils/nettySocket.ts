import { getAccessToken, getTenantId } from '@/utils/auth'

/**
 * Netty IM WebSocket 消息类型（对齐 shengyu-core `MessageType` / `im.json.v1`）
 */
export const NettyMessageType = {
  HEARTBEAT_REQ: 1,
  HEARTBEAT_RESP: 2,
  AUTH_REQ: 3,
  AUTH_RESP: 4,
  CLOSE: 5,
  PROBE: 6,
  PROBE_RESP: 7,
  SYSTEM_NOTIFY: 200,
  BADGE_UPDATE: 204
} as const

export interface NettyEnvelope {
  header?: {
    messageId?: string | number
    messageType?: number
    timestamp?: number
    extra?: Record<string, any> | string
  }
  body?: Record<string, any>
}

export type NettySocketEvent =
  | { type: 'connected' }
  | { type: 'disconnected'; reason?: string }
  | { type: 'message'; messageType: number; envelope: NettyEnvelope }

type NettySocketListener = (event: NettySocketEvent) => void

const DEVICE_ID_STORAGE_KEY = 'SHENGYU_WEB_ADMIN_DEVICE_ID'
const HEARTBEAT_INTERVAL_MS = 30_000
const INITIAL_RECONNECT_DELAY_MS = 2_000
const MAX_RECONNECT_DELAY_MS = 30_000
const NON_RETRYABLE_CLOSE_ACTIONS = new Set(['KICKED', 'LOGOUT', 'REVOKED'])

let ws: WebSocket | null = null
let authenticated = false
let manualClosed = false
let reconnectAttempt = 0
let reconnectTimer: ReturnType<typeof setTimeout> | null = null
let heartbeatTimer: ReturnType<typeof setInterval> | null = null
const listeners = new Set<NettySocketListener>()

const getOrCreateDeviceId = (): string => {
  try {
    const cached = localStorage.getItem(DEVICE_ID_STORAGE_KEY)
    if (cached) {
      return cached
    }
    const generated =
      typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
        ? `web-admin-${crypto.randomUUID()}`
        : `web-admin-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`
    localStorage.setItem(DEVICE_ID_STORAGE_KEY, generated)
    return generated
  } catch {
    return `web-admin-${Date.now()}`
  }
}

const nextMessageId = (prefix: string): string =>
  `${prefix}-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`

const resolveWsUrl = (): string => {
  const explicitWsUrl = import.meta.env.VITE_WS_URL
  if (explicitWsUrl) {
    return explicitWsUrl
  }
  const baseUrl = (import.meta.env.VITE_BASE_URL || '').trim()
  if (/^https?:\/\//i.test(baseUrl)) {
    return `${baseUrl.replace(/^http/i, 'ws').replace(/\/+$/, '')}/ws`
  }
  const protocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:'
  return `${protocol}//${window.location.host}/ws`
}

const emit = (event: NettySocketEvent) => {
  listeners.forEach((listener) => {
    try {
      listener(event)
    } catch {
      // 忽略单个订阅者的异常，避免影响其它监听方
    }
  })
}

const clearHeartbeat = () => {
  if (heartbeatTimer) {
    clearInterval(heartbeatTimer)
    heartbeatTimer = null
  }
}

const clearReconnect = () => {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer)
    reconnectTimer = null
  }
}

const sendEnvelope = (messageType: number, prefix: string, body: Record<string, any> = {}) => {
  if (!ws || ws.readyState !== WebSocket.OPEN) {
    return
  }
  ws.send(
    JSON.stringify({
      header: {
        messageId: nextMessageId(prefix),
        messageType,
        timestamp: Date.now()
      },
      body
    })
  )
}

const startHeartbeat = () => {
  clearHeartbeat()
  heartbeatTimer = setInterval(() => {
    if (authenticated && ws && ws.readyState === WebSocket.OPEN) {
      sendEnvelope(NettyMessageType.HEARTBEAT_REQ, 'hb')
    }
  }, HEARTBEAT_INTERVAL_MS)
}

const scheduleReconnect = () => {
  if (manualClosed || reconnectTimer || !getAccessToken() || listeners.size === 0) {
    return
  }
  const delay = Math.min(INITIAL_RECONNECT_DELAY_MS * Math.pow(2, reconnectAttempt), MAX_RECONNECT_DELAY_MS)
  reconnectAttempt += 1
  reconnectTimer = setTimeout(() => {
    reconnectTimer = null
    connectNettySocket()
  }, delay)
}

const parseExtraAction = (envelope: NettyEnvelope): string => {
  if (typeof envelope.body?.action === 'string') {
    return envelope.body.action.toUpperCase()
  }
  const extra = envelope.header?.extra
  if (typeof extra === 'string') {
    try {
      const parsed = JSON.parse(extra)
      if (typeof parsed?.action === 'string') {
        return parsed.action.toUpperCase()
      }
    } catch {
      return ''
    }
  } else if (extra && typeof extra.action === 'string') {
    return extra.action.toUpperCase()
  }
  return ''
}

const handleMessage = (raw: string) => {
  let envelope: NettyEnvelope
  try {
    envelope = JSON.parse(raw)
  } catch {
    return
  }
  const messageType = envelope.header?.messageType
  if (typeof messageType !== 'number') {
    return
  }

  if (messageType === NettyMessageType.PROBE_RESP) {
    const token = getAccessToken()
    if (!token) {
      disconnectNettySocket()
      return
    }
    const tenantId = getTenantId()
    sendEnvelope(NettyMessageType.AUTH_REQ, 'auth', {
      accessToken: token,
      tenantId: tenantId != null ? String(tenantId) : '',
      deviceType: 1, // 1 = Web（与 im_message.proto 定义一致，不与移动端 2/3 互踢）
      deviceId: getOrCreateDeviceId(),
      deviceName: 'Web Admin',
      clientVersion: '1.0.0',
      locale: navigator.language || 'zh-CN'
    })
    return
  }

  if (messageType === NettyMessageType.AUTH_RESP) {
    if (envelope.body?.success === true) {
      authenticated = true
      reconnectAttempt = 0
      startHeartbeat()
      emit({ type: 'connected' })
    } else {
      const code = Number(envelope.body?.code || 0)
      if (code === 400 || code === 401) {
        manualClosed = true
      }
      ws?.close()
    }
    return
  }

  if (messageType === NettyMessageType.HEARTBEAT_RESP) {
    return
  }

  if (messageType === NettyMessageType.CLOSE) {
    const action = parseExtraAction(envelope)
    if (NON_RETRYABLE_CLOSE_ACTIONS.has(action)) {
      manualClosed = true
    }
    ws?.close()
    return
  }

  emit({ type: 'message', messageType, envelope })
}

/** 建立 Netty WebSocket 连接（已连接或正在连接时幂等返回） */
export const connectNettySocket = () => {
  if (typeof window === 'undefined' || typeof WebSocket === 'undefined') {
    return
  }
  const token = getAccessToken()
  if (!token) {
    return
  }
  if (ws && (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)) {
    return
  }

  manualClosed = false
  clearReconnect()

  try {
    const socket = new WebSocket(resolveWsUrl(), ['im.json.v1'])
    ws = socket

    socket.onopen = () => {
      authenticated = false
      sendEnvelope(NettyMessageType.PROBE, 'probe', {
        codec: 'json',
        features: { ack: false }
      })
    }

    socket.onmessage = (event) => {
      if (typeof event.data === 'string') {
        handleMessage(event.data)
      }
    }

    socket.onerror = () => {
      // 错误后由 onclose 统一清理与退避重连
    }

    socket.onclose = (event) => {
      if (ws === socket) {
        ws = null
      }
      authenticated = false
      clearHeartbeat()
      emit({ type: 'disconnected', reason: event.reason })
      scheduleReconnect()
    }
  } catch {
    ws = null
    authenticated = false
    scheduleReconnect()
  }
}

/** 主动断开 Netty WebSocket 连接并取消自动重连 */
export const disconnectNettySocket = () => {
  manualClosed = true
  authenticated = false
  clearHeartbeat()
  clearReconnect()
  if (ws) {
    const current = ws
    ws = null
    try {
      current.close()
    } catch {
      // ignore
    }
  }
}

/** 订阅 Netty WebSocket 事件，返回取消订阅函数 */
export const subscribeNettySocket = (listener: NettySocketListener): (() => void) => {
  listeners.add(listener)
  return () => {
    listeners.delete(listener)
  }
}
