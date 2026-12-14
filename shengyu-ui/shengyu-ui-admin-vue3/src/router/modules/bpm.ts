import { Layout } from '@/utils/routerHelper'

const bpmRouter: AppRouteRecordRaw[] = [
  {
    path: '/bpm',
    component: Layout,
    name: 'Bpm',
    meta: {
      title: '工作流中心',
      icon: 'ep:connection'
    },
    children: [
      {
        path: 'form',
        component: () => import('@/views/bpm/flow/form/index.vue'),
        name: 'BpmForm',
        meta: { title: '表单管理', icon: 'ep:document' }
      },
      {
        path: 'group',
        component: () => import('@/views/bpm/flow/group/index.vue'),
        name: 'BpmGroup',
        meta: { title: '流程模型', icon: 'ep:share' }
      },
      {
        path: 'create',
        component: () => import('@/views/bpm/flow/create/index.vue'),
        name: 'BpmCreate',
        meta: { title: '流程设计', noCache: true, hidden: true, activeMenu: '/bpm/group' }
      },
      {
        path: 'launch',
        component: () => import('@/views/bpm/approve/launch/index.vue'),
        name: 'BpmLaunch',
        meta: { title: '发起申请', icon: 'ep:promotion' }
      },
      {
        path: 'center',
        component: () => import('@/views/bpm/approve/center/index.vue'),
        name: 'BpmCenter',
        meta: { title: '流程中心', icon: 'ep:tickets' }
      },
      {
        path: 'pending-approval',
        component: () => import('@/views/bpm/approve/pendingApproval/index.vue'),
        name: 'BpmPendingApproval',
        meta: { title: '待我审批', icon: 'ep:bell', hidden: true }
      },
      {
        path: 'approved',
        component: () => import('@/views/bpm/approve/approved/index.vue'),
        name: 'BpmApproved',
        meta: { title: '我已审批', icon: 'ep:finished', hidden: true }
      },
      {
        path: 'my-application',
        component: () => import('@/views/bpm/approve/myApplication/index.vue'),
        name: 'BpmMyApplication',
        meta: { title: '我发起的', icon: 'ep:tickets', hidden: true }
      },
      {
        path: 'my-received',
        component: () => import('@/views/bpm/approve/myReceived/index.vue'),
        name: 'BpmMyReceived',
        meta: { title: '抄送我的', icon: 'ep:message', hidden: true }
      },
      {
        path: 'monitor',
        component: () => import('@/views/bpm/flow/processMonitor/index.vue'),
        name: 'BpmMonitor',
        meta: { title: '流程监控', icon: 'ep:monitor' }
      },
      {
        path: 'transfer-configure',
        component: () => import('@/views/bpm/flow/transferConfigure/index.vue'),
        name: 'BpmTransferConfigure',
        meta: { title: '转办配置', icon: 'ep:switch' }
      }
    ]
  }
]

export default bpmRouter
