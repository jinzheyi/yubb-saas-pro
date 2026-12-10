import { defHttp } from '@/config/axios/defHttpCompat';
import { useMessage } from '@/hooks/web/useMessage';

const { createMessage, createWarningModal } = useMessage();
const glob = { domainUrl: import.meta.env.VITE_BASE_URL || '' };

/**
 * 导出文件xlsx的mime-type
 */
export const XLSX_MIME_TYPE = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
/**
 * 导出文件xlsx的文件后缀
 */
export const XLSX_FILE_SUFFIX = '.xlsx';

export function useMethods() {
  /**
   * 导出zip
   * @param name
   * @param url
   */
  async function exportZip(name, url, params) {
    const data = await defHttp.get({ url: url, params: params, responseType: 'blob' }, { isTransformResponse: false });
    if (!data) {
      createMessage.warning('文件下载失败');
      return;
    }
    if (!name || typeof name != 'string') {
      name = '导出文件';
    }
    const blobOptions = { type: 'application/zip' };
    const fileSuffix = '.zip';
    if (typeof window.navigator.msSaveBlob !== 'undefined') {
      window.navigator.msSaveBlob(new Blob([data], blobOptions), name + fileSuffix);
    } else {
      const url = window.URL.createObjectURL(new Blob([data], blobOptions));
      const link = document.createElement('a');
      link.style.display = 'none';
      link.href = url;
      link.setAttribute('download', name + fileSuffix);
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link); //下载完成移除元素
      window.URL.revokeObjectURL(url); //释放掉blob对象
    }
  }
  /**
   * 导出xls
   * @param name
   * @param url
   */
  async function exportXls(name, url, params, isXlsx = false, type = 'get') {
    let data;
    if (type == 'get') {
      data = await defHttp.get({ url: url, params: params, responseType: 'blob' }, { isTransformResponse: false });
    } else {
      data = await defHttp.post({ url: url, data: params, responseType: 'blob' }, { isTransformResponse: false });
    }
    if (!data) {
      createMessage.warning('文件下载失败');
      return;
    }
    if (!name || typeof name != 'string') {
      name = '导出文件';
    }
    const blobOptions = { type: 'application/vnd.ms-excel' };
    let fileSuffix = '.xls';
    if (isXlsx === true) {
      blobOptions['type'] = XLSX_MIME_TYPE;
      fileSuffix = XLSX_FILE_SUFFIX;
    }
    if (typeof window.navigator.msSaveBlob !== 'undefined') {
      window.navigator.msSaveBlob(new Blob([data], blobOptions), name + fileSuffix);
    } else {
      const url = window.URL.createObjectURL(new Blob([data], blobOptions));
      const link = document.createElement('a');
      link.style.display = 'none';
      link.href = url;
      link.setAttribute('download', name + fileSuffix);
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link); //下载完成移除元素
      window.URL.revokeObjectURL(url); //释放掉blob对象
    }
  }

  /**
   * 导入xls
   * @param data 导入的数据
   * @param url
   * @param success 成功后的回调
   */
  async function importXls(data, url, success) {
    const isReturn = (fileInfo) => {
      try {
        if (fileInfo.code === 201) {
          const {
            message,
            result: { msg, fileUrl, fileName },
          } = fileInfo;
          const href = glob.uploadUrl + fileUrl;
          createWarningModal({
            title: message,
            centered: false,
            content: `<div>
                                <span>${msg}</span><br/>
                              
                              </div>`,
          });
          //update-begin---author:wangshuai ---date:20221121  for：[VUEN-2827]导入无权限，提示图标错误------------
        } else if (fileInfo.code === 500 || fileInfo.code === 510) {
          createMessage.error(fileInfo.message || `${data.file.name} 导入失败`);
          //update-end---author:wangshuai ---date:20221121  for：[VUEN-2827]导入无权限，提示图标错误------------
        } else {
          createMessage.success(fileInfo.message || `${data.file.name} 文件上传成功`);
        }
        // 导入返回文件
        //   //update-begin---author:wangshuai ---date:20221121  for：[VUEN-2827]导入无权限，提示图标错误------------
        //   if (fileInfo.code === 500 || fileInfo.code === 510) {
        //     createMessage.error(fileInfo.message || `${data.file.name} 导入失败`);
        //     //update-end---author:wangshuai ---date:20221121  for：[VUEN-2827]导入无权限，提示图标错误------------
        //   } else if (fileInfo.type === 'application/json') {
        //     createMessage.success(fileInfo.message || `${data.file.name} 文件上传成功`);
        //   } else {
        //     let url = window.URL.createObjectURL(new Blob([fileInfo], { type: 'application/vnd.ms-excel' }));
        //     let link = document.createElement('a');
        //     link.style.display = 'none';
        //     link.href = url;
        //     link.setAttribute('download', '导入失败情况说明表.xlsx');
        //     document.body.appendChild(link);
        //     link.click();
        //     document.body.removeChild(link); //下载完成移除元素
        //     window.URL.revokeObjectURL(url); //释放掉blob对象
        //   }
      } catch (error) {
        console.log('导入的数据异常', error);
      } finally {
        typeof success === 'function' ? success(fileInfo) : '';
      }
    };
    await defHttp.uploadFile({ url }, { file: data.file }, { success: isReturn });
  }

  return {
    handleExportXls: (name: string, url: string, params?: object, type?: string) => exportXls(name, url, params, false, type),
    handleImportXls: (data, url, success) => importXls(data, url, success),
    handleExportXlsx: (name: string, url: string, params?: object, type?: string) => exportXls(name, url, params, true, type),
    handleExportZip: (name: string, url: string, params?: object) => exportZip(name, url, params),
  };
}
