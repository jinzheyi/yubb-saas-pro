/**
 * 流程模型发布前校验（纯函数，零依赖，便于单测）。
 *
 * 规则与后端 ModelHelper.checkNodeModel / checkConditionNode / checkExistApprovalNode 对齐，
 * 并在前端补充可读的定位信息（节点名称 + 具体原因），让运维在「发布」前就能直接看懂并修正，
 * 不用等后端报错再猜是哪一个节点的问题。
 */

const VALID_OPERATORS = ['==', '!=', '>', '>=', '<', '<=', 'include', 'notinclude', 'empty', 'not_empty'];

const TYPE_LABELS = {
  0: '发起人',
  1: '审批节点',
  2: '抄送节点',
  3: '条件分支',
  4: '条件路由',
  5: '子流程',
  6: '延迟等待',
  7: '触发器',
  8: '并行分支',
  9: '包容分支',
  23: '路由分支',
  30: '自动通过',
  31: '自动拒绝',
  '-1': '结束',
};

function typeLabel(type) {
  return TYPE_LABELS[type] || `类型${type}节点`;
}

function nodeDisplayName(node, fallback) {
  if (node && node.nodeName) return node.nodeName;
  return fallback || typeLabel(Number(node && node.type));
}

function hasChildren(node) {
  return !!(node && node.childNode);
}

function isEmptyList(v) {
  return !Array.isArray(v) || v.length === 0;
}

/**
 * 校验条件组（conditionList: 二维数组 [组][条件]）。
 * 返回错误描述数组。
 */
function validateConditionRows(conditionList, ownerLabel, errors) {
  if (isEmptyList(conditionList)) {
    return;
  }
  conditionList.forEach((group, gi) => {
    if (!Array.isArray(group) || group.length === 0) {
      errors.push(`${ownerLabel} 的第 ${gi + 1} 组条件为空，请添加条件或删除该条件组`);
      return;
    }
    group.forEach((cond, ci) => {
      const prefix = `${ownerLabel} 的第 ${gi + 1} 组第 ${ci + 1} 条条件`;
      if (!cond || !String(cond.field || '').trim()) {
        errors.push(`${prefix}未选择条件字段`);
        return;
      }
      if (!VALID_OPERATORS.includes(cond.operator)) {
        errors.push(`${prefix}的运算符为空或不受支持（${cond.operator ?? '空'}）`);
      }
      const op = cond.operator;
      if (op !== 'empty' && op !== 'not_empty') {
        if (cond.value === undefined || cond.value === null || String(cond.value).trim() === '') {
          errors.push(`${prefix}未填写比较值`);
        }
      }
    });
  });
}

/**
 * 校验流程模型（根节点为发起人节点 type=0）。
 *
 * @param {Object} rootNode 流程模型根节点（nodeConfig）
 * @returns {string[]} 错误列表；空数组表示校验通过
 */
export function validateProcessModel(rootNode) {
  const errors = [];
  if (!rootNode || typeof rootNode !== 'object' || Array.isArray(rootNode)) {
    return ['流程模型为空，请先设计流程'];
  }

  let approvalCount = 0;
  const nodeKeyOwner = new Map();
  const allNodeKeys = new Set();
  const realNodes = [];

  // 第一遍：收集节点、检查 nodeKey 重复/缺失
  const collect = (node, parent, inCondition) => {
    if (!node || typeof node !== 'object') return;
    const type = Number(node.type);
    realNodes.push({ node, parent, inCondition });

    if (!node.nodeKey) {
      errors.push(`节点「${nodeDisplayName(node)}」缺少节点标识(nodeKey)，请打开该节点重新保存一次`);
    } else if (nodeKeyOwner.has(node.nodeKey)) {
      errors.push(
        `节点标识(nodeKey)重复：「${nodeDisplayName(node)}」与「${nodeKeyOwner.get(node.nodeKey)}」使用了相同的标识 ${node.nodeKey}，请删除其中一个或重新保存节点以重新生成`
      );
    } else {
      nodeKeyOwner.set(node.nodeKey, nodeDisplayName(node));
    }
    if (node.nodeKey) allNodeKeys.add(node.nodeKey);

    // 分支容器：分支项本身也是模型中的节点
    ['conditionNodes', 'parallelNodes', 'inclusiveNodes'].forEach((key) => {
      if (Array.isArray(node[key])) {
        node[key].forEach((branch) => {
          collect(branch, node, key === 'conditionNodes' ? true : inCondition);
        });
      }
    });

    // 路由分支的 routeNodes 属于"跳转规则"，其 nodeKey 是跳转目标引用，不做节点标识重复校验
    if (Array.isArray(node.routeNodes)) {
      node.routeNodes.forEach((route) => {
        if (route && route.childNode) {
          collect(route.childNode, node, inCondition);
        }
      });
    }

    if (node.childNode) {
      collect(node.childNode, node, inCondition);
    }
  };
  collect(rootNode, null, false);

  // 第二遍：按节点类型逐项校验
  realNodes.forEach(({ node, inCondition }) => {
    const type = Number(node.type);
    const name = nodeDisplayName(node);
    const label = `${typeLabel(type)}「${name}」`;

    if (type === 1) {
      approvalCount++;
      const setType = Number(node.setType);
      if ([1, 3, 7].includes(setType) && isEmptyList(node.nodeAssigneeList)) {
        if (setType === 1) {
          errors.push(`${label}未配置审批人，请选择具体成员`);
        } else if (setType === 3) {
          errors.push(`${label}未配置审批角色，请选择角色`);
        } else {
          errors.push(`${label}未配置审批部门，请选择部门`);
        }
      }
    } else if (type === 2) {
      if (node.allowSelection !== true && isEmptyList(node.nodeAssigneeList)) {
        errors.push(`${label}未配置抄送人，且未开启「允许发起人自选」`);
      }
    } else if (type === 4) {
      const branches = Array.isArray(node.conditionNodes) ? node.conditionNodes : [];
      if (branches.length === 0) {
        errors.push(`${label}未配置任何条件分支`);
      }
      let emptyConditionCount = 0;
      let emptyChildCount = 0;
      branches.forEach((branch, bi) => {
        const branchName = nodeDisplayName(branch, `条件${bi + 1}`);
        const branchLabel = `${label}的分支「${branchName}」`;
        if (isEmptyList(branch.conditionList)) {
          emptyConditionCount++;
        } else {
          validateConditionRows(branch.conditionList, branchLabel, errors);
        }
        if (!hasChildren(branch)) {
          emptyChildCount++;
        }
      });
      if (emptyConditionCount > 1) {
        errors.push(`${label}存在 ${emptyConditionCount} 个未配置条件的默认分支，最多只能保留 1 个默认（兜底）分支`);
      }
      if (emptyChildCount > 1) {
        errors.push(`${label}存在 ${emptyChildCount} 个分支未配置任何节点，最多只能有 1 个空分支`);
      }
    } else if (type === 5) {
      if (!node.callProcess) {
        errors.push(`${label}未选择要调用的子流程`);
      }
    } else if (type === 6) {
      const time = node.extendConfig && node.extendConfig.time;
      if (Number(node.delayType) === 2) {
        if (!time) {
          errors.push(`${label}未设置自动计算的触发时刻（HH:mm:ss）`);
        }
      } else if (!time || !String(time).includes(':')) {
        errors.push(`${label}未设置等待时长`);
      }
    } else if (type === 7) {
      const cfg = (node.extendConfig && node.extendConfig.triggerConfig) || null;
      const extend = node.extendConfig || {};
      // 兼容旧版的 trigger/args 配置，存在时不做动作级校验
      if (cfg && !extend.trigger && !extend.args) {
        const action = cfg.actionCode;
        if (action === 'http_webhook' && !String(cfg.url || '').trim()) {
          errors.push(`${label}选择了 HTTP Webhook 动作，但未填写回调 URL`);
        } else if (action === 'datasource' && !cfg.dsCode) {
          errors.push(`${label}选择了数据源动作，但未绑定数据源`);
        } else if (action === 'spring_bean' && (!cfg.beanName || !cfg.methodName)) {
          errors.push(`${label}选择了 Spring Bean 动作，但未填写 Bean 名称或方法名`);
        }
      }
    } else if (type === 8) {
      const branches = Array.isArray(node.parallelNodes) ? node.parallelNodes : [];
      if (branches.length < 2) {
        errors.push(`${label}至少需要配置 2 个分支`);
      }
      branches.forEach((branch, bi) => {
        if (!hasChildren(branch)) {
          errors.push(`${label}的分支「${nodeDisplayName(branch, `分支${bi + 1}`)}」未配置任何节点`);
        }
      });
    } else if (type === 9) {
      const branches = Array.isArray(node.inclusiveNodes) ? node.inclusiveNodes : [];
      if (branches.length < 2) {
        errors.push(`${label}至少需要配置 2 个分支`);
      }
      let emptyConditionCount = 0;
      branches.forEach((branch, bi) => {
        const branchName = nodeDisplayName(branch, `包容条件${bi + 1}`);
        const branchLabel = `${label}的分支「${branchName}」`;
        if (isEmptyList(branch.conditionList)) {
          emptyConditionCount++;
        } else {
          validateConditionRows(branch.conditionList, branchLabel, errors);
        }
      });
      if (emptyConditionCount > 1) {
        errors.push(`${label}存在 ${emptyConditionCount} 个未配置条件的默认分支，最多只能保留 1 个默认（兜底）分支`);
      }
    } else if (type === 23) {
      const routes = Array.isArray(node.routeNodes) ? node.routeNodes : [];
      if (routes.length === 0) {
        errors.push(`${label}至少需要配置一条路由分支`);
      }
      const needCondition = hasChildren(node);
      routes.forEach((route, ri) => {
        const routeName = nodeDisplayName(route, `路由${ri + 1}`);
        const routeLabel = `${label}的「${routeName}」`;
        if (!route.nodeKey) {
          errors.push(`${routeLabel}未选择跳转目标节点`);
        } else if (!allNodeKeys.has(route.nodeKey)) {
          errors.push(`${routeLabel}的跳转目标节点不存在（${route.nodeKey}），请重新选择`);
        }
        if (needCondition && isEmptyList(route.conditionList)) {
          errors.push(`${routeLabel}未配置进入条件`);
        } else if (!isEmptyList(route.conditionList)) {
          validateConditionRows(route.conditionList, routeLabel, errors);
        }
      });
    } else if (type === 30 || type === 31) {
      const autoLabel = type === 30 ? '自动通过' : '自动拒绝';
      if (!inCondition) {
        errors.push(`${label}必须放在条件分支（条件路由）内使用`);
      }
      if (hasChildren(node)) {
        errors.push(`${label}后面不能再挂接其它节点，请把后续节点移出该${autoLabel}节点`);
      }
    }
  });

  if (approvalCount === 0) {
    errors.push('流程中至少需要配置一个审批节点');
  }

  // 去重（同一节点问题只提示一次）
  return Array.from(new Set(errors));
}
