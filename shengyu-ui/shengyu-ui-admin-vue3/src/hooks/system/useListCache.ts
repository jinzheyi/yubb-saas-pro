import { ref, Ref } from 'vue';
import { useListCacheStore } from '@/store/modules/listCache';

export interface UseListCacheConfig {
  /** 缓存名称 */
  cacheName: string;
  /** 需要特殊处理的日期字段 */
  dateFields?: string[];
  /** 表单实例 */
  form: any;
  /** 分页对象 */
  pagination: any;
  /** 需要恢复的状态字段映射 */
  stateFields?: {
    prop: string;
    defaultValue: any;
    state: Ref<any>;
  }[];
}

export function useListCache(config: UseListCacheConfig) {
  const listCacheStore = useListCacheStore();

  const restoreCache = () => {
    try {
      if (!listCacheStore.isCache(config.cacheName)) return false;

      const cachedData = listCacheStore.getCacheInfo(config.cacheName);
      console.log(cachedData);
      // 恢复基础字段
      config.stateFields?.forEach((field) => {
        const value = cachedData[field.prop] ?? field.defaultValue;
        if (field.state) {
          field.state.value = value;
        }
        // @ts-ignore
        // 这里需要组件通过ref暴露状态字段
      });

      // 设置分页
      config.pagination({
        current: cachedData.pageNo || 1,
        pageSize: cachedData.pageSize || 10,
      });

      // 处理日期字段
      config.dateFields?.forEach((field) => {
        if (cachedData[`${field}_begin`]) {
          cachedData[field] = [cachedData[`${field}_begin`], cachedData[`${field}_end`]];
        }
      });
      const form = config.form();
      // 设置表单值
      form.setFieldsValue({
        ...cachedData,
        ...Object.fromEntries(Object.entries(cachedData).filter(([_, v]) => v !== undefined)),
      });
      return true;
    } catch (e) {
      console.error('缓存恢复失败:', e);
      return true;
    }
  };

  return {
    restoreCache,
  };
}

/**
 * 使用示例：
 * const { restoreCache } = useListCache({
 *   cacheName: 'progressReportList',
 *   dateFields: ['dueDate', 'downDate'],
 *   form: getForm(),
 *   pagination: setPagination,
 *   stateFields: [
 *     { prop: 'status', defaultValue: '99' },
 *     { prop: 'tzid', defaultValue: '' }
 *   ]
 * });
 */
