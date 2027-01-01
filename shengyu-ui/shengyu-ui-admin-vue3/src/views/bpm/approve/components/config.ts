import { formatTimestamp } from '@/utils/datetime';


export type ChildNodeCommon = {
  nodeKey: string;
  nodeName: string;
  // 0:发起人 1:审批人 2:抄送人 3:条件审批 4:条件分支 5:办理子流程 6:定时器在务 7:触发器在务 8:并行路由 9:包容路由 23:路由分支
  type: number;
  // 填充自定义状态 0: 已执行(success) 1:执行中(error) // 默认未执行(info)
  local_status?: string;
  p_nodeNames?: string[]; // 填充自定义状态
  p_nodeKeys?: string[]; // 填充自定义状态
  childNode: ModelContentConfig | null;
  // 备选数据
  nodeCandidate?: {
    // 0:用户 1: 角色
    type: 0 | 1;
    assignees?: { name: string; id: string }[];
  };
};
export type ModelContentConfig = ChildNodeCommon & {
  /*nodeKey: string
  nodeName: string
  // 0:发起人 1:审批人 2:抄送人 3:条件审批 4:条件分支 5:办理子流程 6:定时器在务 7:触发器在务 8:并行路由 9:包容路由 23:路由分支
  type: number
  // 填充自定义状态 0: 已执行(success) 1:执行中(error) // 默认未执行(info)
  local_status?: string
  p_nodeNames?: string[] // 填充自定义状态
  p_nodeKeys?: string[] // 填充自定义状态
  childNode: ModelContentConfig | null
  // lastNode_local_status?: string // 结束标记状态标记*/
  // 条件路由节点(type:4): conditionNodes[]
  conditionNodes?: (ChildNodeCommon & {
    // nodeKey: string
    // nodeName: string
    // // 填充自定义状态 0: 已执行(success) 1:执行中(error) // 默认未执行(info)
    // local_status?: string
    // childNode: ModelContentConfig
    conditionList?: any[];
  })[];
  // 并行路由节点(type:8): parallelNodes[]
  parallelNodes?: (ChildNodeCommon & {
    // conditionList?: any[]
  })[];
  // 包容路由节点(type:9): inclusiveNodes[]
  inclusiveNodes?: (ChildNodeCommon & {
    // conditionList?: any[]
  })[];
  // 路由分支节点(type:23): routeNodes[]
  routeNodes?: ChildNodeCommon[];
};
type RenderNodes = {
  [key: string]: 0 | 1; // 0已执行 1执行中
};
export const package_modelContentConfig = (data: ModelContentConfig, renderNodes: RenderNodes) => {
  /**local_status: 0: 已执行(success) 1:执行中(error) // 默认未执行(info)*/
  // 通过nodeName 作为唯一值 记录 每个key(nodeName) 对应的childNode 信息
  const nodeKeyObj: { [nodeKey: string]: ModelContentConfig } = {};
  const traverseBranchList = (branches: ChildNodeCommon[] | undefined, _p_nodeKeys: string[]) => {
    if (!branches || !Array.isArray(branches)) return;
    branches.forEach((v) => {
      if (v.nodeKey) {
        v.p_nodeKeys = _p_nodeKeys;
        nodeKeyObj[v.nodeKey] = v as ModelContentConfig;
      }
      fn(v.childNode, v.nodeKey ? [..._p_nodeKeys, v.nodeKey] : _p_nodeKeys);
    });
  };
  const fn = (data: ModelContentConfig | null, p_nodeKeys: string[] = []) => {
    if (!data) return;
    data.p_nodeKeys = p_nodeKeys;
    // 记录
    nodeKeyObj[data.nodeKey] = data;
    const _p_nodeKeys = [...p_nodeKeys, data.nodeKey];
    traverseBranchList(data.conditionNodes, _p_nodeKeys);
    traverseBranchList(data.parallelNodes, _p_nodeKeys);
    traverseBranchList(data.inclusiveNodes, _p_nodeKeys);
    traverseBranchList(data.routeNodes, _p_nodeKeys);
    if (data.childNode) {
      // 正常子节点
      fn(data.childNode, _p_nodeKeys);
    }
  };
  fn(data);

  // 给需要修改状态的*/
  const local_status_obj = {
    0: 'success', // 已执行
    1: 'error', // 执行中
  };
  let cur_nodeKey = '';
  /**local_status: 0: 已执行(success) 1:执行中(error) // 默认未执行(info)*/
  Object.keys(renderNodes).forEach((nodeKey) => {
    const local_status = local_status_obj[renderNodes[nodeKey]] || '';
    const node = nodeKeyObj[nodeKey];
    if (node) {
      node.local_status = local_status;
      // 执行中的key 提取出来
      if (node.local_status === 'error') {
        cur_nodeKey = nodeKey;
      }
    }
  });

  const curNode = nodeKeyObj[cur_nodeKey] as ModelContentConfig;
  // 如果有执行中的 node 给父级做状态渲染
  if (curNode) {
    const p_nodeKeys = curNode.p_nodeKeys || [];
    if (p_nodeKeys.length) {
      p_nodeKeys.forEach((nodeKeys) => {
        const p_node = nodeKeyObj[nodeKeys];
        // 父级node 设置为 已执行
        // if (!p_node.local_status) {
        if (p_node) {
          // 如果是条件节点
          if (p_node.conditionNodes && Array.isArray(p_node.conditionNodes)) {
            const idx = p_node.conditionNodes.findIndex((v) => v.childNode?.nodeKey === curNode.nodeKey);
            p_node.conditionNodes.forEach((v, i) => {
              if (i === idx) {
                v.local_status = 'success';
              } else {
                v.local_status = 'info';
              }
            });
          } else {
            // 普通节点
            p_node.local_status = 'success';
          }
        }
      });
    }
  }

  // 给没有标记 local_status 的 默认填充 未处理
  Object.keys(nodeKeyObj).forEach((nodeKey) => {
    const node = nodeKeyObj[nodeKey];
    if (!node.local_status) {
      node.local_status = 'info';
    }
    // 如果是分支节点 进一步判断
    for (const branchKey of ['conditionNodes', 'parallelNodes', 'inclusiveNodes', 'routeNodes'] as const) {
      const branches = node[branchKey];
      if (branches && Array.isArray(branches)) {
        branches.forEach((v) => {
          const local_status = local_status_obj[renderNodes[v.nodeKey]];
          if (local_status) {
            v.local_status = local_status;
          }
        });
      }
    }
  });
};

//打印模块

// 获取审批状态
const getApprovalStatus = (type) => {
  const statusMap = {
    1: '审批通过',
    2: '审批拒绝',
    3: '撤销审批',
    4: '超时结束',
    5: '强制终止',
    6: '自动通过',
    7: '自动拒绝',
    '-1': '暂存待审'
    // 根据你的实际类型补充
  }
  return statusMap[type] || '处理中'
}

// 数据处理函数
// 通用动态表单打印数据处理
export const generatePrintTableData = (formData: Record<string, any> = {}, _processType?: string) => {
  return Object.entries(formData).map(([field, value]) => ({
    label: field,
    value: typeof value === "object" && value !== null ? JSON.stringify(value) : (value ?? ""),
    field,
    fullRow: false,
  }))
}

// HTML 转义，防止打印模板与表格插值触发 Stored XSS
export const escapeHtml = (val: any): string => {
  if (val === null || val === undefined) return ''
  return String(val)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;')
}

// 清洗不可信 HTML（移除 script/iframe/object/embed 等危险标签以及 on*= 事件属性和 javascript: 协议）
export const sanitizeHtml = (html: string): string => {
  if (!html) return ''
  try {
    if (typeof DOMParser !== 'undefined') {
      const parser = new DOMParser()
      const doc = parser.parseFromString(String(html), 'text/html')
      const forbiddenTags = ['script', 'iframe', 'object', 'embed', 'applet', 'form', 'base', 'meta', 'link', 'svg', 'math', 'style']
      forbiddenTags.forEach((tag) => {
        doc.querySelectorAll(tag).forEach((el) => el.remove())
      })
      doc.querySelectorAll('*').forEach((el) => {
        for (const attr of Array.from(el.attributes)) {
          const name = attr.name.toLowerCase()
          const val = (attr.value || '').trim().toLowerCase().replace(/\s+/g, '')
          if (
            name.startsWith('on') ||
            name === 'srcdoc' ||
            ((name === 'href' || name === 'src' || name === 'xlink:href' || name === 'action' || name === 'formaction') &&
              (val.startsWith('javascript:') || val.startsWith('vbscript:') || val.startsWith('data:text/html')))
          ) {
            el.removeAttribute(attr.name)
          }
        }
      })
      return doc.body.innerHTML
    }
  } catch {
    // fallback to regex below
  }
  return String(html)
    .replace(/<\s*(script|iframe|object|embed|applet|form|base|meta|link)\b[^>]*>[\s\S]*?<\s*\/\s*\1\s*>/gi, '')
    .replace(/<\s*(script|iframe|object|embed|applet|form|base|meta|link)\b[^>]*\/?>/gi, '')
    .replace(/\son[a-z]+\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+)/gi, '')
    .replace(/(href|src|xlink:href|action|formaction)\s*=\s*(['"]?)\s*(?:javascript|vbscript|data:text\/html):/gi, '$1=$2#blocked:')
}

// 使用iframe打印
export const printWithIframe = (html: string, _title?: string) => {
  return new Promise<void>((resolve, reject) => {
    const printIframe = document.createElement("iframe")
    printIframe.style.position = "absolute"
    printIframe.style.width = "0"
    printIframe.style.height = "0"
    printIframe.style.left = "-9999px"
    document.body.appendChild(printIframe)

    const frameDoc = printIframe.contentWindow?.document || printIframe.contentDocument
    if (!frameDoc) {
      reject(new Error("无法创建打印iframe"))
      return
    }

    const safeHtml = sanitizeHtml(String(html || ''))

    frameDoc.open()
    frameDoc.write(safeHtml)
    frameDoc.close()

    printIframe.onload = () => {
      try {
        setTimeout(() => {
          printIframe.contentWindow?.focus()
          printIframe.contentWindow?.print()
          setTimeout(() => {
            document.body.removeChild(printIframe)
            resolve()
          }, 1000)
        }, 500)
      } catch (error) {
        document.body.removeChild(printIframe)
        reject(error)
      }
    }
  })
}

// 通用审批单打印HTML生成
export const createPrintTableHTML = (
  tableData: Array<{ label: string; value: any }>,
  detailData: Record<string, any> = {},
  activeData: Array<Record<string, any>> = [],
  _typeKey?: string,
  _priceResult?: any[]
) => {
  const safeProcessName = escapeHtml(detailData.processName || "审批单")
  const rows = (tableData || [])
    .map(
      (item) =>
        `<tr><th style="width:160px;text-align:left;padding:8px;border:1px solid #ddd;background:#f8f9fa;">${escapeHtml(item.label)}</th><td style="padding:8px;border:1px solid #ddd;">${escapeHtml(item.value ?? "")}</td></tr>`
    )
    .join("")
  const historyRows = (activeData || [])
    .map(
      (node) =>
        `<tr><td style="padding:6px;border:1px solid #ddd;">${escapeHtml(node.taskName || "-")}</td><td style="padding:6px;border:1px solid #ddd;">${escapeHtml(node.operator || "-")}</td><td style="padding:6px;border:1px solid #ddd;">${escapeHtml(node.opinion || "-")}</td><td style="padding:6px;border:1px solid #ddd;">${escapeHtml(node.createTime || "-")}</td></tr>`
    )
    .join("")
  return `<!DOCTYPE html><html><head><meta charset="utf-8"><title>${safeProcessName}</title></head><body style="font-family:sans-serif;padding:24px;">
    <h2 style="text-align:center;margin-bottom:16px;">${safeProcessName}</h2>
    <table style="width:100%;border-collapse:collapse;margin-bottom:20px;">${rows}</table>
    ${historyRows ? `<h4>审批记录</h4><table style="width:100%;border-collapse:collapse;"><tr><th style="padding:6px;border:1px solid #ddd;background:#f8f9fa;">节点</th><th style="padding:6px;border:1px solid #ddd;background:#f8f9fa;">处理人</th><th style="padding:6px;border:1px solid #ddd;background:#f8f9fa;">意见</th><th style="padding:6px;border:1px solid #ddd;background:#f8f9fa;">时间</th></tr>${historyRows}</table>` : ""}
  </body></html>`
}
