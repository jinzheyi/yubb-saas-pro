/*
 * @Description: 
 * @Author: 
 * @Date: 2026-01-13 09:42:27
 */
import { BasicColumn } from '@/components/Table';
import { FormSchema } from '@/components/Table';

export const columnsList: BasicColumn[] = [
  {
    title: '流程ID',
    align: 'center',
    dataIndex: 'instanceId',
    resizable: true,
    width: 180,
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
    width: 150,
  },
  {
    title: '实例状态',
    align: 'center',
    dataIndex: 'instanceState',
    resizable: true,
    width: 120,
  },
  {
    title: '申请人',
    align: 'center',
    dataIndex: 'createBy',
    resizable: true,
    width: 120,
  },
  {
    title: '未操作者',
    align: 'center',
    dataIndex: 'taskActorList',
    resizable: true,
    width: 180,
  },

];

export const searchFormSchema : FormSchema[] = [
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