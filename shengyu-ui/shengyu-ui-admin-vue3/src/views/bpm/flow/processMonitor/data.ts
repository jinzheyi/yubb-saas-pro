/*
 * @Description: 
 * @Author: 
 * @Date: 2026-01-13 09:42:27
 */
import { BasicColumn } from '@/components/Table';
import { FormSchema } from '@/components/Table';
import bpmProcessApi from '@/api/bpm/process';

let categoryOptionsPromise: Promise<Array<{ label: string; value: any }>> | null = null;
let categoryTreeCache: any[] = [];

const loadCategoryTree = async () => {
  if (categoryTreeCache.length) return categoryTreeCache;
  if (!categoryOptionsPromise) {
    categoryOptionsPromise = bpmProcessApi
      .progressListCategoryApi({})
      .then((res: any) => {
        const list = Array.isArray(res) ? res : res?.data || res?.list || res?.records || [];
        categoryTreeCache = Array.isArray(list) ? list : [];
        return categoryTreeCache;
      })
      .catch(() => {
        categoryOptionsPromise = null;
        return [];
      });
  }
  await categoryOptionsPromise;
  return categoryTreeCache;
};

const loadCategoryOptions = async () => {
  const tree = await loadCategoryTree();
  const options: Array<{ label: string; value: any }> = [];
  const walk = (nodes: any[], depth = 0) => {
    (nodes || []).forEach((node: any) => {
      if (!node) return;
      if (node.categoryId !== undefined && node.categoryId !== null) {
        options.push({
          label: `${'　'.repeat(depth)}${node.categoryName || node.categoryId}`,
          value: node.categoryId,
        });
      }
      if (Array.isArray(node.children) && node.children.length) {
        walk(node.children, depth + 1);
      }
    });
  };
  walk(tree);
  return options;
};

const loadProcessOptions = async () => {
  const tree = await loadCategoryTree();
  const options: Array<{ label: string; value: any }> = [];
  const walk = (nodes: any[]) => {
    (nodes || []).forEach((node: any) => {
      if (!node) return;
      (node.processList || []).forEach((proc: any) => {
        const id = proc.processId ?? proc.id;
        if (id !== undefined && id !== null) {
          options.push({
            label: proc.processName || proc.name || String(id),
            value: id,
          });
        }
      });
      if (Array.isArray(node.children) && node.children.length) {
        walk(node.children);
      }
    });
  };
  walk(tree);
  return options;
};

export const columnsList: BasicColumn[] = [
  {
    title: 'bpm.k0879',
    align: 'center',
    dataIndex: 'instanceId',
    resizable: true,
    width: 150,
  },
  {
    title: 'bpm.k0887',
    align: 'center',
    dataIndex: 'processName',
    resizable: true,
  },
  {
    title: 'bpm.k1106',
    align: 'center',
    dataIndex: 'currentNodeName',
    resizable: true,
  },
  {
    title: 'bpm.k0441',
    align: 'center',
    dataIndex: 'instanceState',
    resizable: true,
    width: 95,
  },
  {
    title: 'bpm.k0977',
    align: 'center',
    dataIndex: 'createBy',
    resizable: true,
    width: 95,
  },
  {
    title: 'bpm.k0826',
    align: 'center',
    dataIndex: 'taskActorList',
    resizable: true,
  },

];

export const searchFormSchema : FormSchema[] = [
  {
    label: 'bpm.k0882',
    field: 'processCategoryId',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      api: loadCategoryOptions,
      placeholder: 'bpm.k1279',
    },
  },
  {
    label: 'bpm.k0633',
    field: 'processId',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      api: loadProcessOptions,
      placeholder: 'bpm.k1278',
    },
  },
  {
    label: 'bpm.k1316',
    field: 'timeoutFilter',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      options: [
        { label: 'bpm.k0180', value: '' },
        { label: 'bpm.k0103', value: '1' },
      ],
      placeholder: 'bpm.k0780',
    },
  },
  {
    label: 'bpm.k0887',
    field: 'processName',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: 'bpm.k1106',
    field: 'currentNodeName',
    component: 'Input',
    colProps: { span: 6 },
  },

  {
    label: 'bpm.k0879',
    field: 'instanceId',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: 'bpm.k0082',
    field: 'businessData',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: 'bpm.k0270',
    field: 'createId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: 'bpm.k0282',
    field: 'beginTime',
    component: 'DatePicker',
    colProps: { span: 6 },
    componentProps: {
      type: 'datetime',
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: 'bpm.k1270',
    },
  },
  {
    label: 'bpm.k0289',
    field: 'endTime',
    component: 'DatePicker',
    colProps: { span: 6 },
    componentProps: {
      type: 'datetime',
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: 'bpm.k1282',
    },
  },
  // {
  //   label: '已经完成',
  //   field: 'completed',
  //   component: 'JSwitch',
  //   componentProps: {
  //     options: [true, false]
  //   },
  //   colProps: { span: 6 },
  // },

  {
    label: 'bpm.k0441',
    field: 'instanceState',
    component: 'JDictSelectTag',
    componentProps: {
      multiple: true,
      dictCode: 'flow_instance_state',
    },
    colProps: { span: 6 },
  },
]