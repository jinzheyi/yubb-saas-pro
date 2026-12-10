/*
 * @Description: 
 * @Author: 
 * @Date: 2025-10-31 11:29:11
 */
import { defineStore } from 'pinia';
interface ListCacheState {
  dataMap: Map<string, any>;
  changeSearch: any;
}

export const useListCacheStore = defineStore({
  id: 'list-cache',
  state: (): ListCacheState => ({
    dataMap: new Map(),
    changeSearch: {
      keyword: '',
      time: 0,
    },
  }),
  getters: {},
  actions: {
    setChangeSearch(time, keyword) {
      this.changeSearch = { time, keyword };
    },
    setCacheInfo(key, data: any) {
      Object.keys(data).forEach((key) => {
        if (data[key] === null || data[key] === undefined || data[key] === '') {
          delete data[key];
        }
      });
      this.dataMap.set(key, data);
    },
    getCacheInfo(key) {
      return this.dataMap.get(key);
    },
    isCache(key) {
      return this.dataMap.has(key);
    },
  },
});
