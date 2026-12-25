/*
 * @Description: 流程转办配置
 * @Author: 
 * @Date: 2026-07-10
 */
import { BasicColumn } from '@/components/Table';
import { FormSchema } from '@/components/Table';
import { bt } from '@/utils/bpmI18n'

// 表格列配置
export const columnsList: BasicColumn[] = [
  {
    title: 'bpm.k1330',
    align: 'center',
    dataIndex: 'userName',
    resizable: true,
  },
  {
    title: 'bpm.k0113',
    align: 'center',
    dataIndex: 'transferName',
    resizable: true,
  },
  {
    title: 'bpm.k1337',
    align: 'center',
    dataIndex: 'beginTime',
    resizable: true,
  },
  {
    title: 'bpm.k1338',
    align: 'center',
    dataIndex: 'endTime',
    resizable: true,
  },
  {
    title: 'bpm.k0967',
    align: 'center',
    dataIndex: 'processScope',
    resizable: true,
    width: 200,
    customRender: ({ value }) => {
      return !value ? '全部流程' : '指定流程';
    },
  },
  {
    title: 'bpm.k0963',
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
      if (Number(record.enable) !== 1) return bt('bpm.k0528');
      const begin = parse(record.beginTime);
      const end = parse(record.endTime);
      if (!isNaN(begin) && now < begin) return bt('bpm.k0824');
      if (!isNaN(end) && now > end) return bt('bpm.k0531');
      return bt('bpm.k1362');
    },
  },
];

// 搜索表单配置
export const searchFormSchema: FormSchema[] = [
  {
    label: 'bpm.k1330',
    field: 'userId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: 'bpm.k0113',
    field: 'transferId',
    component: 'JSelectUserByDept',
    colProps: { span: 6 },
    componentProps: {
      store: 'id',
      getPopupContainer: (node) => node?.parentNode,
    },
  },
  {
    label: 'bpm.k0963',
    field: 'enable',
    component: 'Select',
    colProps: { span: 6 },
    componentProps: {
      options: [
        { label: 'bpm.k0346', value: 1 },
        { label: 'bpm.k1022', value: 0 },
      ],
      placeholder: 'bpm.k1250',
      allowClear: true,
    },
  },
];

// 新增/编辑表单配置
export const formSchema: FormSchema[] = [
  {
    label: 'bpm.k1330',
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
    label: 'bpm.k0113',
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
    label: 'bpm.k1337',
    field: 'beginTime',
    component: 'DatePicker',
    required: true,
    componentProps: {
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: 'bpm.k1270',
    },
  },
  {
    label: 'bpm.k1338',
    field: 'endTime',
    component: 'DatePicker',
    required: true,
    componentProps: {
      showTime: true,
      format: 'YYYY-MM-DD HH:mm:ss',
      valueFormat: 'YYYY-MM-DD HH:mm:ss',
      placeholder: 'bpm.k1282',
    },
  },
  {
    label: 'bpm.k0333',
    field: 'transferExisting',
    component: 'Switch',
    defaultValue: 0,
    componentProps: {
      checkedValue: 1,
      unCheckedValue: 0,
    },
  },
];
