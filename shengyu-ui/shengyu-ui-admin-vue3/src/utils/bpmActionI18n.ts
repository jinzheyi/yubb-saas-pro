import { useLocaleStoreWithOut } from '@/store/modules/locale'

interface ActionMetaLike {
  actionCode?: string
  actionName?: string
  description?: string
  sourceType?: string
  sourceLocation?: string
  category?: string
  [key: string]: any
}

const EN_ACTION_MAP: Record<
  string,
  { name: string; desc: string; sourceType: string; sourceLocation?: string }
> = {
  set_field: {
    name: 'Set Form Field',
    desc: 'Write fixed values, system variables, or other form fields into current process variables without code',
    sourceType: 'Built-in',
    sourceLocation: 'Built-in No-Code Rule Engine (no code or param mapping needed)'
  },
  validate_rule: {
    name: 'Rule Validation Intercept',
    desc: 'Configure business validation rules without code; block and show error message when conditions fail',
    sourceType: 'Built-in',
    sourceLocation: 'Built-in No-Code Rule Engine (no code or param mapping needed)'
  },
  datasource: {
    name: 'Dynamic DataSource Execution',
    desc: 'Execute SQL or query against a configured dynamic datasource',
    sourceType: 'Built-in',
    sourceLocation: 'Dynamic DataSource Engine'
  },
  http_webhook: {
    name: 'HTTP Webhook Callback',
    desc: 'Send an HTTP request to an external webhook or microservice endpoint',
    sourceType: 'Built-in',
    sourceLocation: 'HTTP Webhook Client'
  },
  spring_bean: {
    name: 'Spring Bean Internal Service',
    desc: 'Invoke an internal Spring Bean method registered in the backend service',
    sourceType: 'Backend Service',
    sourceLocation: 'Spring ApplicationContext'
  },
  system_log: {
    name: 'Process Node Audit Log',
    desc: 'Record an audit log entry for the current process node execution',
    sourceType: 'Built-in',
    sourceLocation: 'BPM Audit Logger'
  },
  leave_query_balance: {
    name: 'Query Employee Leave Balance',
    desc: 'Query available, used, and frozen leave days by userId and leaveType',
    sourceType: 'Backend Action',
    sourceLocation: 'LeaveBalanceBpmAction (@BpmAction)'
  },
  leave_deduct_balance: {
    name: 'Deduct Leave Balance on Final Approval',
    desc: 'Convert frozen annual/comp leave to used on final approval; deduct personal leave directly',
    sourceType: 'Backend Action',
    sourceLocation: 'LeaveBalanceBpmAction (@BpmAction)'
  },
  leave_freeze_balance: {
    name: 'Freeze Leave Quota on Launch',
    desc: 'Pre-reserve annual or comp leave quota when the process is launched',
    sourceType: 'Backend Action',
    sourceLocation: 'LeaveBalanceBpmAction (@BpmAction)'
  }
}

export function localizeBpmAction<T extends ActionMetaLike>(act: T): T {
  const locale = useLocaleStoreWithOut().getCurrentLocale?.lang || 'zh-CN'
  if (locale === 'zh-CN' || !act?.actionCode) {
    return act
  }
  const en = EN_ACTION_MAP[act.actionCode]
  if (!en) {
    return act
  }
  return {
    ...act,
    actionName: en.name,
    description: en.desc,
    sourceType: en.sourceType,
    sourceLocation: en.sourceLocation || act.sourceLocation
  }
}
