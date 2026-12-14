import { getAccessToken, getTenantId } from '@/utils/auth';

/**
 * 获取统一的文件上传接口地址（修正 VITE_APP_BASE_API 未定义的历史问题）
 */
export function getUploadUrl(): string {
  const baseUrl = import.meta.env.VITE_BASE_URL || '';
  const apiUrl = import.meta.env.VITE_API_URL || '/admin-api';
  const normalizedBase = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl;
  const normalizedApi = apiUrl.startsWith('/') ? apiUrl : `/${apiUrl}`;
  return `${normalizedBase}${normalizedApi}/infra/file/upload`;
}

/**
 * 获取文件上传所需的鉴权与多租户请求头
 */
export function getUploadHeaders(): Record<string, string> {
  const headers: Record<string, string> = {};
  const token = getAccessToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  const tenantId = getTenantId();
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
