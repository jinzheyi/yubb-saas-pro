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
    title: '流程ID',
    align: 'center',
    dataIndex: 'instanceId',
    resizable: true,
    width: 150,
  },
  {
    title: '流程名称',
    align: 'center',
    dataIndex: 'processName',
    resizable: true,
  },
  {
    title: '节点名称',
    align: 'center',
    dataIndex: 'currentNodeName',
    resizable: true,
  },
  {
    title: '实例状态',
    align: 'center',
    dataIndex: 'instanceState',
    resizable: true,
    width: 95,
  },
  {
    title: '申请人',
    align: 'center',
    dataIndex: 'createBy',
    resizable: true,
    width: 95,
  },
  {
    title: '未操作者',
    align: 'center',
    dataIndex: 'taskActorList',
    resizable: true,
  },

];

export const searchFormSchema : FormSchema[] = [
  {
    label: '流程分类',
    field: 'processCategoryId',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      api: loadCategoryOptions,
      placeholder: '请选择流程分类',
    },
  },
  {
    label: '所属流程',
    field: 'processId',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      api: loadProcessOptions,
      placeholder: '请选择流程',
    },
  },
  {
    label: '超时筛选',
    field: 'timeoutFilter',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      options: [
        { label: '全部', value: '' },
        { label: '仅超时实例（已超时/已超期未办）', value: '1' },
      ],
      placeholder: '是否超时',
    },
  },
  {
    label: '流程名称',
    field: 'processName',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: '节点名称',
    field: 'currentNodeName',
    component: 'Input',
    colProps: { span: 6 },
  },

  {
    label: '流程ID',
    field: 'instanceId',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: '业务数据',
    field: 'businessData',
    component: 'Input',
    colProps: { span: 6 },
  },
  {
    label: '发起人',
    field: 'createId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: '发起开始时间',
    field: 'beginTime',
    component: 'DatePicker',
    colProps: { span: 6 },
    componentProps: {
      type: 'datetime',
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: '请选择开始时间',
    },
  },
  {
    label: '发起结束时间',
    field: 'endTime',
    component: 'DatePicker',
    colProps: { span: 6 },
    componentProps: {
      type: 'datetime',
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: '请选择结束时间',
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
    label: '实例状态',
    field: 'instanceState',
    component: 'JDictSelectTag',
    componentProps: {
      multiple: true,
      dictCode: 'flow_instance_state',
    },
    colProps: { span: 6 },
  },
]