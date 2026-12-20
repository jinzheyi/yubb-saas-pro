/*
 * @Description:
 * @Author:
 * @Date: 2025-09-17 09:37:04
 */
import { defineStore } from 'pinia';
interface TabState {
  [key: string]: any;
}

const initialState = () => {
  return {
    pageDataCache: {
      '流程设计': null,  // 缓存流程设计页面的数据
      '扩展设置': null   // 缓存扩展设置页面的数据
    }
  };
};
// 审核条目
export const useFlowStore = defineStore({
  id: 'flowMonitor',
  state: initialState,
  getters: {
     // 获取页面缓存数据
    getPageData: (state) => {
      return (pageName: string) => state.pageDataCache[pageName];
    },
    
  },
  actions: {
    getAllPageData() {
      return { ...this.pageDataCache };
    },
    // 更新页面数据到缓存
    updatePageData(pageName: string, data: any) {
      this.pageDataCache[pageName] = data;
    },
    
    // 清空所有缓存
    clearAllCache() {
      this.pageDataCache = {
        '流程设计': null,
        '扩展设置': null
      };
    },
    
    // 确保数据结构正确
    ensureDataStructure() {
      if (!this.pageDataCache) {
        this.pageDataCache = {
          '流程设计': null,
          '扩展设置': null
        };
      }
    }
  },
  persist: {
    key: 'flow-monitor-store',
    afterRestore: (context) => {
      context.store.ensureDataStructure();
    },
  },
});

export default useFlowStore;
