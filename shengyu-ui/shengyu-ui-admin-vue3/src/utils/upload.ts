import { getAccessToken, getTenantId } from '@/utils/auth';

/**
 * 获取统一的文件上传接口地址（修正 VITE_APP_BASE_API 未定义的历史问题，并兼容移动端 WebView 内存态 apiBaseUrl）
 */
export function getUploadUrl(): string {
  const mobileAuth = typeof window !== 'undefined' ? (window as any).__BPM_MOBILE_AUTH__ : null;
  if (mobileAuth?.apiBaseUrl) {
    const mobileBase = String(mobileAuth.apiBaseUrl).replace(/\/+$/, '');
    return `${mobileBase}/infra/file/upload`;
  }
  const baseUrl = import.meta.env.VITE_BASE_URL || '';
  const apiUrl = import.meta.env.VITE_PLATFORM_API_URL || '/platform-api';
  const normalizedBase = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl;
  const normalizedApi = apiUrl.startsWith('/') ? apiUrl : `/${apiUrl}`;
  return `${normalizedBase}${normalizedApi}/infra/file/upload`;
}

/**
 * 获取文件上传所需的鉴权与多租户请求头（优先读取移动端 WebView 内存态鉴权，其次读取 localStorage）
 */
export function getUploadHeaders(): Record<string, string> {
  const headers: Record<string, string> = {};
  const mobileAuth = typeof window !== 'undefined' ? (window as any).__BPM_MOBILE_AUTH__ : null;
  const token = mobileAuth?.accessToken || getAccessToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  const tenantId = mobileAuth?.tenantId ?? getTenantId();
  if (tenantId !== undefined && tenantId !== null && tenantId !== '') {
    headers['tenant-id'] = String(tenantId);
  }
  return headers;
}

/**
 * 统一解析上传接口响应，兼容 { code: 0, data: url } 与历史 { result: { url, fileName } }
 */
export function parseUploadResponse(response: any, fallbackName = ''): { name: string; url: string } | null {
  if (!response) return null;
  // 圣钰标准 CommonResult<String>: { code: 0, data: "https://..." }
  if (response.code === 0 && response.data) {
    if (typeof response.data === 'string') {
      const url = response.data;
      const name = fallbackName || url.split('/').pop() || '附件';
      return { name, url };
    }
    if (typeof response.data === 'object' && response.data.url) {
      return {
        name: response.data.name || response.data.fileName || fallbackName || '附件',
        url: response.data.url,
      };
    }
  }
  // 兼容旧格式 { result: { url, fileName } }
  if (response.result && response.result.url) {
    return {
      name: response.result.fileName || response.result.name || fallbackName || '附件',
      url: response.result.url,
    };
  }
  return null;
}

/**
 * 规范化后端返回的文件/签章 URL：
 * - Web 端遇到本地/局域网绝对地址（如 http://MacBook-Pro-3.local:48080/platform-api/...）时，
 *   转为同源相对路径（/platform-api/...），避免跨源、mDNS 或 Chrome 本地网络权限拦截；
 * - 移动端 WebView 态则对齐到移动端传入的 apiBaseUrl。
 */
export function normalizeFileAssetUrl(rawUrl?: string | null): string {
  if (!rawUrl || typeof rawUrl !== 'string') return '';
  const trimmed = rawUrl.trim();
  if (!/^https?:\/\//i.test(trimmed)) return trimmed;
  try {
    const parsed = new URL(trimmed);
    const mobileAuth = typeof window !== 'undefined' ? (window as any).__BPM_MOBILE_AUTH__ : null;
    if (mobileAuth?.apiBaseUrl) {
      const targetBase = new URL(String(mobileAuth.apiBaseUrl));
      const host = parsed.hostname.toLowerCase();
      if (host === '127.0.0.1' || host === 'localhost' || host.endsWith('.local')) {
        parsed.protocol = targetBase.protocol;
        parsed.hostname = targetBase.hostname;
        parsed.port = targetBase.port;
        return parsed.toString();
      }
      return trimmed;
    }
    if (
      parsed.pathname.startsWith('/platform-api/') ||
      parsed.pathname.startsWith('/admin-api/')
    ) {
      const host = parsed.hostname.toLowerCase();
      const isLocalOrLan =
        host === 'localhost' ||
        host === '127.0.0.1' ||
        host.endsWith('.local') ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        (typeof window !== 'undefined' && host === window.location.hostname.toLowerCase());
      if (isLocalOrLan) {
        return `${parsed.pathname}${parsed.search}${parsed.hash}`;
      }
    }
  } catch {}
  return trimmed;
}
