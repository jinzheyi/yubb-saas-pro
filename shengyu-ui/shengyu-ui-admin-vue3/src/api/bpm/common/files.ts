/**
 * 文件辅助接口适配层：
 * 原 `/v1/service-file/batchGetUrl` 与 `/v1/service-file/removeBind` 端点在当前后端不存在，
 * 上传文件直接由 `/infra/file/upload` 返回完整可访问 URL，因此此处提供无报错的本地兼容实现。
 */
function batchGetUrlApi(data: any): Promise<{ data: any[] }> {
  const list = Array.isArray(data?.fileIdList) ? data.fileIdList : Array.isArray(data) ? data : [];
  const rows = list
    .filter((item: any) => item !== null && item !== undefined && item !== '')
    .map((item: any) => {
      if (typeof item === 'object') {
        const url = item.url || '';
        const name = item.name || item.fileName || (url ? url.split('/').pop() : '') || '附件';
        return {
          id: item.id || url,
          name,
          fileName: name,
          url,
          size: Number(item.size ?? item.fileSize ?? 0) || 0,
          fileType: item.fileType || (name.includes('.') ? name.slice(name.lastIndexOf('.') + 1) : ''),
        };
      }
      const str = String(item);
      const isUrl = /^https?:\/\//i.test(str) || str.startsWith('/');
      const name = isUrl ? str.split('/').pop() || '附件' : str;
      return {
        id: str,
        name,
        fileName: name,
        url: isUrl ? str : '',
        size: 0,
        fileType: name.includes('.') ? name.slice(name.lastIndexOf('.') + 1) : '',
      };
    });
  return Promise.resolve({ data: rows });
}

function deleteUrlApi(_data: any): Promise<{ data: boolean }> {
  return Promise.resolve({ data: true });
}

export default {
  batchGetUrlApi,
  deleteUrlApi,
};
