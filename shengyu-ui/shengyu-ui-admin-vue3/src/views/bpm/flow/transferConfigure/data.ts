/*
 * @Description: 流程转办配置
 * @Author: 
 * @Date: 2026-07-10
 */
import { BasicColumn } from '@/components/Table';
import { FormSchema } from '@/components/Table';

// 表格列配置
export const columnsList: BasicColumn[] = [
  {
    title: '转交人',
    align: 'center',
    dataIndex: 'userName',
    resizable: true,
  },
  {
    title: '代理人',
    align: 'center',
    dataIndex: 'transferName',
    resizable: true,
  },
  {
    title: '转办开始时间',
    align: 'center',
    dataIndex: 'beginTime',
    resizable: true,
  },
  {
    title: '转办结束时间',
    align: 'center',
    dataIndex: 'endTime',
    resizable: true,
  },
  {
    title: '生效流程范围',
    align: 'center',
    dataIndex: 'processScope',
    resizable: true,
    width: 200,
    customRender: ({ value }) => {
      return !value ? '全部流程' : '指定流程';
    },
  },
  {
    title: '状态',
    align: 'center',
    dataIndex: 'enable',
    resizable: true,
    width: 100,
    customRender: ({ record }) => {
      const now = Date.now();
      const parse = (v: any) => {
        if (!v) return NaN;
        return new Date(String(v).replace(/-/g, '/')).getTime();
      };
      if (Number(record.enable) !== 1) return '已禁用';
      const begin = parse(record.beginTime);
      const end = parse(record.endTime);
      if (!isNaN(begin) && now < begin) return '未开始';
      if (!isNaN(end) && now > end) return '已过期';
      return '进行中';
    },
  },
];

// 搜索表单配置
export const searchFormSchema: FormSchema[] = [
  {
    label: '转交人',
    field: 'userId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: '代理人',
    field: 'transferId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: '状态',
    field: 'enable',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      options: [
        { label: '启用', value: 1 },
        { label: '禁用', value: 0 },
      ],
      placeholder: '请选择',
      allowClear: true,
    },
  },
];

// 新增/编辑表单配置
export const formSchema: FormSchema[] = [
  {
    label: '转交人',
    field: 'userId',
    component: 'JSelectUserByDept',
    required: true,
    componentProps: ({ formModel }) => {
      return {
        store: 'id',
        getPopupContainer: (node) => node?.parentNode,
      };
    },
  },
  {
    label: '代理人',
    field: 'transferId',
    component: 'JSelectUserByDept',
    required: true,
    componentProps: ({ formModel }) => {
      return {
        store: 'id',
        getPopupContainer: (node) => node?.parentNode,
      };
    },
  },
  {
    label: '转办开始时间',
    field: 'beginTime',
    component: 'DatePicker',
    required: true,
    componentProps: {
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: '请选择开始时间',
    },
  },
  {
    label: '转办结束时间',
    field: 'endTime',
    component: 'DatePicker',
    required: true,
    componentProps: {
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: '请选择结束时间',
    },
  },
  {
    label: '同步转交在途待办',
    field: 'transferExisting',
    component: 'Switch',
    defaultValue: 0,
    componentProps: {
      checkedValue: 1,
      unCheckedValue: 0,
    },
  },
];
