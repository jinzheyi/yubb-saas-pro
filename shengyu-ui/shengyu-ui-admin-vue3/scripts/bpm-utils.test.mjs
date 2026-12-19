/**
 * 流程设计器纯逻辑回归测试（Node 直接运行，不依赖 vitest/jest）：
 *   node scripts/bpm-utils.test.mjs
 *
 * 覆盖：
 *  - extendConfig：patchExtendConfig 保留未知键 / mergeExtendConfig 不可变 / ensureNodeKeys 不覆盖路由目标引用
 *  - validateModel：发布前校验各类节点规则（与后端 ModelHelper 对齐）
 *  - formFields：extractFieldLabelMap 主表/明细/系统变量标签映射
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function loadEsmAsCommon(sourcePath, exports) {
  let code = fs.readFileSync(sourcePath, 'utf8');
  code = code.replace(/^export\s+function\s+/gm, 'function ');
  code = code.replace(/^export\s+const\s+/gm, 'const ');
  code = code.replace(/^export\s+default\s+/gm, 'const __default = ');
  code += `\nreturn { ${exports.join(', ')} };`;
  // eslint-disable-next-line no-new-func
  return new Function(code)();
}

const extend = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/scWorkflow/utils/extendConfig.js'),
  ['patchExtendConfig', 'mergeExtendConfig', 'getExtendConfig', 'generateNodeKey', 'ensureNodeKeys']
);
const validator = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/scWorkflow/utils/validateModel.js'),
  ['validateProcessModel']
);
const formFields = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/scWorkflow/utils/formFields.js'),
  ['extractFormFieldGroups', 'extractFieldLabelMap']
);
const auditDiff = loadEsmAsCommon(
  path.join(root, 'src/views/bpm/flow/processMonitor/auditDiff.js'),
  ['buildAuditDiff', 'countAuditChanges']
);
const processDiff = loadEsmAsCommon(
  path.join(root, 'src/views/bpm/flow/processMonitor/processDiff.js'),
  ['buildProcessDiff', 'formatProcessDiffText']
);
const fieldRefs = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/packages/utils/fieldRefs.js'),
  ['collectFieldReferences', 'renameFieldKeyReferences']
);
const arithmetic = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/packages/utils/arithmetic.js'),
  ['evalArithmetic']
);
const monitorMetrics = loadEsmAsCommon(
  path.join(root, 'src/views/bpm/flow/processMonitor/monitorMetrics.js'),
  ['METRIC_TIPS', 'formatDurationMinutes', 'formatRate', 'buildTrendBars', 'buildMonitorAlerts', 'sortNodeDurations']
);

const codeField = loadEsmAsCommon(
  path.join(root, 'src/components/flowComponents/scWorkflow/utils/codeField.js'),
  ['validateCodeFormat', 'generateCode', 'deriveCodeFromName', 'extractDataSourceParams', 'extractJsonKeys', 'CODE_FIELD_HELP']
);

let passed = 0;
const failures = [];
function test(name, fn) {
  try {
    fn();
    passed++;
    console.log(`  ✓ ${name}`);
  } catch (e) {
    failures.push({ name, message: e.message });
    console.log(`  ✗ ${name}\n    ${e.message}`);
  }
}
function assert(cond, msg) {
  if (!cond) throw new Error(msg || 'assertion failed');
}
function assertEq(actual, expected, msg) {
  if (actual !== expected) throw new Error(`${msg || 'assertEq'}: expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`);
}

console.log('extendConfig');
test('patchExtendConfig 保留未知键并写回目标对象', () => {
  const node = { extendConfig: { lifecycleHooks: { a: 1 }, triggerConfig: { url: 'x' }, formConfig: [] } };
  extend.patchExtendConfig(node, { formConfig: [{ id: 'f1' }] });
  assertEq(node.extendConfig.lifecycleHooks.a, 1, 'lifecycleHooks 应保留');
  assertEq(node.extendConfig.triggerConfig.url, 'x', 'triggerConfig 应保留');
  assertEq(node.extendConfig.formConfig.length, 1, 'formConfig 应更新');
});

test('mergeExtendConfig 不修改原对象', () => {
  const base = { a: 1 };
  const merged = extend.mergeExtendConfig(base, { b: 2 });
  assertEq(merged.a, 1);
  assertEq(merged.b, 2);
  assertEq(base.b, undefined, '原对象不应被修改');
});

test('getExtendConfig 对缺失/非法配置返回默认值', () => {
  assertEq(extend.getExtendConfig({}, 'x', 'def'), 'def');
  assertEq(extend.getExtendConfig({ extendConfig: { x: 0 } }, 'x', 'def'), 0);
  assertEq(extend.getExtendConfig({ extendConfig: null }, 'x', 'def'), 'def');
});

test('generateNodeKey 生成类型前缀且唯一', () => {
  const k1 = extend.generateNodeKey(1);
  const k2 = extend.generateNodeKey(1);
  assert(/^node_1_[a-z0-9]+$/.test(k1), `格式不符: ${k1}`);
  assert(k1 !== k2, '两次生成应不重复');
});

test('ensureNodeKeys 补齐分支节点 key，但不覆盖 routeNodes 的跳转目标引用', () => {
  const rootNode = {
    nodeName: '发起人',
    nodeKey: 'root',
    type: 0,
    childNode: {
      nodeName: '条件路由',
      type: 4,
      conditionNodes: [{ nodeName: '条件1', type: 3 }, { nodeName: '条件2', type: 3, childNode: { nodeName: '审批', type: 1 } }],
      childNode: {
        nodeName: '路由分支',
        nodeKey: 'route_node',
        type: 23,
        routeNodes: [{ nodeName: '路由1', nodeKey: 'target_node_key', conditionList: [] }],
      },
    },
  };
  const changed = extend.ensureNodeKeys(rootNode);
  assert(changed === true, '应返回已补齐');
  assert(!!rootNode.childNode.nodeKey, '条件路由节点应生成 nodeKey');
  assert(!!rootNode.childNode.conditionNodes[0].nodeKey, '条件分支节点应生成 nodeKey');
  assertEq(rootNode.childNode.childNode.routeNodes[0].nodeKey, 'target_node_key', '路由跳转目标引用不应被改写');
});

console.log('\nvalidateModel');
function makeValidModel() {
  return {
    nodeName: '发起人',
    nodeKey: 'start',
    type: 0,
    childNode: {
      nodeName: '审批人',
      nodeKey: 'approve_1',
      type: 1,
      setType: 1,
      nodeAssigneeList: [{ id: '1', name: '张三' }],
      examineMode: 1,
      childNode: {
        nodeName: '抄送人',
        nodeKey: 'cc_1',
        type: 2,
        allowSelection: false,
        nodeAssigneeList: [{ id: '2', name: '李四' }],
        childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
      },
    },
  };
}

test('合法流程模型通过校验', () => {
  assertEq(JSON.stringify(validator.validateProcessModel(makeValidModel())), '[]');
});

test('空模型 / 无审批节点被拦截', () => {
  assert(validator.validateProcessModel(null).length > 0);
  const model = { nodeName: '发起人', nodeKey: 'start', type: 0, childNode: { nodeName: '结束', nodeKey: 'end', type: -1 } };
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('至少需要配置一个审批节点')), errors.join('|'));
});

test('指定成员审批人未配置成员被拦截', () => {
  const model = makeValidModel();
  model.childNode.nodeAssigneeList = [];
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未配置审批人')), errors.join('|'));
});

test('部门审批人（setType=7）未选部门被拦截', () => {
  const model = makeValidModel();
  model.childNode.setType = 7;
  model.childNode.nodeAssigneeList = [];
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未配置审批部门')), errors.join('|'));
});

test('nodeKey 重复被拦截', () => {
  const model = makeValidModel();
  model.childNode.childNode.nodeKey = 'approve_1';
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('nodeKey)重复')), errors.join('|'));
});

test('抄送人未配置且不允许自选被拦截', () => {
  const model = makeValidModel();
  model.childNode.childNode.nodeAssigneeList = [];
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未配置抄送人')), errors.join('|'));
});

test('条件分支多个默认分支被拦截；合法配置通过', () => {
  const model = makeValidModel();
  model.childNode.childNode.childNode = {
    nodeName: '条件路由',
    nodeKey: 'branch_1',
    type: 4,
    conditionNodes: [
      { nodeName: '条件1', nodeKey: 'c1', type: 3, conditionMode: 1, conditionList: [] },
      { nodeName: '条件2', nodeKey: 'c2', type: 3, conditionMode: 1, conditionList: [] },
    ],
    childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
  };
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('默认分支')), errors.join('|'));

  // 第一个分支配置完整条件
  model.childNode.childNode.childNode.conditionNodes[0].conditionList = [
    [{ field: 'days', label: '天数', operator: '>', value: '3', type: 'form' }],
  ];
  const errors2 = validator.validateProcessModel(model);
  assert(!errors2.some((e) => e.includes('默认分支')), errors2.join('|'));
});

test('条件缺少字段/值被拦截', () => {
  const model = makeValidModel();
  model.childNode.childNode.childNode = {
    nodeName: '条件路由',
    nodeKey: 'branch_1',
    type: 4,
    conditionNodes: [
      {
        nodeName: '条件1',
        nodeKey: 'c1',
        type: 3,
        conditionMode: 1,
        conditionList: [[{ field: 'days', label: '天数', operator: '>', value: '', type: 'form' }]],
      },
      { nodeName: '条件2', nodeKey: 'c2', type: 3, conditionMode: 1, conditionList: [] },
      { nodeName: '条件3', nodeKey: 'c3', type: 3, conditionMode: 1, conditionList: [] },
    ],
    childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
  };
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未填写比较值')), errors.join('|'));
});

test('路由分支：必须选跳转目标、配置进入条件且目标节点存在', () => {
  const model = makeValidModel();
  model.childNode.childNode.childNode = {
    nodeName: '路由分支',
    nodeKey: 'route_1',
    type: 23,
    routeNodes: [{ nodeName: '路由1', nodeKey: '', conditionList: [] }],
    childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
  };
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未选择跳转目标节点')), errors.join('|'));
  assert(errors.some((e) => e.includes('未配置进入条件')), errors.join('|'));

  // 修正为合法跳转目标与条件
  model.childNode.childNode.childNode.routeNodes = [
    {
      nodeName: '路由1',
      nodeKey: 'start',
      conditionList: [[{ field: 'amount', label: '金额', operator: '>=', value: '1000', type: 'form' }]],
    },
  ];
  const errors2 = validator.validateProcessModel(model);
  assertEq(JSON.stringify(errors2), '[]');

  // 跳转目标不存在
  model.childNode.childNode.childNode.routeNodes[0].nodeKey = 'not_exists';
  const errors3 = validator.validateProcessModel(model);
  assert(errors3.some((e) => e.includes('跳转目标节点不存在')), errors3.join('|'));
});

test('自动通过节点必须在条件分支内且不能挂后续节点', () => {
  const model = makeValidModel();
  model.childNode.childNode.childNode = { nodeName: '自动通过', nodeKey: 'ap1', type: 30, childNode: null };
  let errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('必须放在条件分支')), errors.join('|'));

  model.childNode.childNode.childNode = {
    nodeName: '条件路由',
    nodeKey: 'branch_1',
    type: 4,
    conditionNodes: [
      {
        nodeName: '条件1',
        nodeKey: 'c1',
        type: 3,
        conditionMode: 1,
        conditionList: [[{ field: 'days', label: '天数', operator: '<=', value: '1', type: 'form' }]],
        childNode: { nodeName: '自动通过', nodeKey: 'ap1', type: 30, childNode: null },
      },
      {
        nodeName: '条件2',
        nodeKey: 'c2',
        type: 3,
        conditionMode: 1,
        conditionList: [],
        childNode: { nodeName: '审批2', nodeKey: 'ap2', type: 1, setType: 5, childNode: null },
      },
    ],
    childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
  };
  errors = validator.validateProcessModel(model);
  assertEq(JSON.stringify(errors), '[]');
});

test('子流程/延迟等待/触发器/并行分支/包容分支 校验', () => {
  const model = makeValidModel();
  model.childNode.childNode.childNode = {
    nodeName: '子流程',
    nodeKey: 'sub_1',
    type: 5,
    childNode: {
      nodeName: '延迟等待',
      nodeKey: 'delay_1',
      type: 6,
      delayType: '1',
      extendConfig: { time: '' },
      childNode: {
        nodeName: '触发器',
        nodeKey: 'trig_1',
        type: 7,
        triggerType: '1',
        extendConfig: { triggerConfig: { actionCode: 'http_webhook', url: '' } },
        childNode: {
          nodeName: '并行分支',
          nodeKey: 'par_1',
          type: 8,
          parallelNodes: [{ nodeName: '分支1', nodeKey: 'p1', type: 3, childNode: null }],
          childNode: {
            nodeName: '包容分支',
            nodeKey: 'inc_1',
            type: 9,
            inclusiveNodes: [
              {
                nodeName: '包容条件1',
                nodeKey: 'i1',
                type: 3,
                conditionList: [[{ field: 'a', operator: '==', value: '1' }]],
                childNode: { nodeName: '审批3', nodeKey: 'ap3', type: 1, setType: 5 },
              },
              { nodeName: '包容条件2', nodeKey: 'i2', type: 3, conditionList: [] },
            ],
            childNode: { nodeName: '结束', nodeKey: 'end', type: -1 },
          },
        },
      },
    },
  };
  const errors = validator.validateProcessModel(model);
  assert(errors.some((e) => e.includes('未选择要调用的子流程')), errors.join('|'));
  assert(errors.some((e) => e.includes('未设置等待时长')), errors.join('|'));
  assert(errors.some((e) => e.includes('未填写回调 URL')), errors.join('|'));
  assert(errors.some((e) => e.includes('至少需要配置 2 个分支')), errors.join('|'));
  assert(errors.some((e) => e.includes('未配置任何节点')), errors.join('|'));
});

console.log('\nformFields');
test('extractFieldLabelMap 包含主表单、明细列与系统变量', () => {
  const structure = {
    fields: [
      { id: 'f1', key: 'leave_type', label: '请假类型', type: 'select' },
      {
        id: 'sub1',
        key: 'items',
        label: '明细',
        type: 'subform',
        list: [[{ columns: [{ id: 'c1', key: 'amount', label: '金额', type: 'number' }] }]],
      },
      { id: 'c1', key: 'amount', label: '金额', type: 'number' },
    ],
  };
  const map = formFields.extractFieldLabelMap(structure);
  assertEq(map['leave_type'], '请假类型');
  assertEq(map['items.amount'], '明细 / 金额');
  assertEq(map['instanceId'], '流程实例ID');
});

test('extractFieldLabelMap 排除 html/divider 等装饰组件', () => {
  const structure = {
    fields: [
      { id: 'f1', key: 'leave_type', label: '请假类型', type: 'select' },
      { id: 'd1', key: 'divider1', label: '分割线', type: 'divider' },
      { id: 'h1', key: 'html1', label: '说明', type: 'html' },
      { id: 'i1', key: 'iframe1', label: '嵌入页', type: 'iframe' },
      { id: 't1', key: 'text1', label: '纯文本', type: 'text' },
    ],
  };
  const map = formFields.extractFieldLabelMap(structure);
  assertEq(map['leave_type'], '请假类型');
  assertEq(map['divider1'], undefined);
  assertEq(map['html1'], undefined);
  assertEq(map['iframe1'], undefined);
  assertEq(map['text1'], undefined);
});

console.log('\nauditDiff');
test('buildAuditDiff 输出字段级变更且变更字段优先', () => {
  const rows = auditDiff.buildAuditDiff(
    JSON.stringify({ assigneeId: '1', nodeKey: 'n1', extend: { timeout: 60 } }),
    JSON.stringify({ assigneeId: '2', nodeKey: 'n1', extend: { timeout: 120 } })
  );
  assertEq(rows.length, 3);
  assertEq(rows[0].changed, true);
  assertEq(rows[0].field, 'assigneeId');
  assertEq(rows[0].before, '1');
  assertEq(rows[0].after, '2');
  assertEq(rows[2].field, 'nodeKey');
  assertEq(rows[2].changed, false);
  assertEq(auditDiff.countAuditChanges('{"a":1}', '{"a":2,"b":3}'), 2);
});

test('buildAuditDiff 对空值与非法 JSON 容错', () => {
  assertEq(auditDiff.buildAuditDiff(null, null).length, 0);
  const rows = auditDiff.buildAuditDiff('not-json', '{"a":1}');
  assert(rows.some((r) => r.field === 'raw'), JSON.stringify(rows));
});

console.log('\nprocessDiff');
test('buildProcessDiff 识别新增/修改/删除节点并汇总', () => {
  const base = {
    nodeConfig: {
      nodeName: '发起人',
      type: 0,
      nodeKey: 'start',
      childNode: {
        nodeName: '审批人',
        type: 1,
        nodeKey: 'n1',
        setType: 1,
        nodeAssigneeList: [{ id: 'u1', name: '张三' }],
        childNode: { nodeName: '结束', type: -1, nodeKey: 'end' },
      },
    },
  };
  const target = {
    nodeConfig: {
      nodeName: '发起人',
      type: 0,
      nodeKey: 'start',
      childNode: {
        nodeName: '审批人',
        type: 1,
        nodeKey: 'n1',
        setType: 1,
        examineMode: 2,
        nodeAssigneeList: [{ id: 'u1', name: '张三' }, { id: 'u2', name: '李四' }],
        childNode: { nodeName: '结束', type: -1, nodeKey: 'end' },
      },
    },
  };
  const diff = processDiff.buildProcessDiff(base, target);
  const changed = diff.rows.find((r) => r.nodeKey === 'n1');
  assert(changed, '应识别到 n1 节点变更');
  assertEq(changed.changeType, 'changed');
  assert(changed.changes.some((c) => c.field === 'assignees'), '应包含审批人变更');
  assert(diff.summary.changed >= 1, JSON.stringify(diff.summary));
  assertEq(processDiff.formatProcessDiffText({ rows: [], summary: { added: 0, changed: 0, removed: 0 } }), '两个版本结构一致');
});

test('buildProcessDiff 支持字符串入参与节点新增', () => {
  const base = JSON.stringify({ nodeConfig: { nodeName: '发起人', type: 0, nodeKey: 'start', childNode: { nodeName: '结束', type: -1, nodeKey: 'end' } } });
  const target = JSON.stringify({
    nodeConfig: {
      nodeName: '发起人',
      type: 0,
      nodeKey: 'start',
      childNode: {
        nodeName: '审批人',
        type: 1,
        nodeKey: 'n2',
        setType: 1,
        nodeAssigneeList: [{ id: 'u1', name: '张三' }],
        childNode: { nodeName: '结束', type: -1, nodeKey: 'end' },
      },
    },
  });
  const diff = processDiff.buildProcessDiff(base, target);
  assert(diff.rows.some((r) => r.nodeKey === 'n2' && r.changeType === 'added'), JSON.stringify(diff.rows));
  assert(processDiff.formatProcessDiffText(diff).includes('新增'), processDiff.formatProcessDiffText(diff));
});

console.log('\nfieldRefs');
test('collectFieldReferences 识别数据联动/公式/逻辑引用', () => {
  const state = {
    fields: [
      { id: 'f1', key: 'amount', label: '金额', type: 'number' },
      { id: 'f2', key: 'total', label: '合计', type: 'formula', options: { expression: '{amount} * 2' } },
    ],
    dataSources: [
      {
        id: 'ds1',
        name: '税率查询',
        watchFields: ['amount'],
        paramMapping: { amt: '${form.amount}' },
        resultMapping: { rate: 'amount' },
      },
    ],
    logic: { visible: [{ ifRules: { filters: [{ conditions: [{ property: 'f1' }] }] } }] },
  };
  const refs = fieldRefs.collectFieldReferences(state, { id: 'f1', key: 'amount' });
  assert(refs.some((r) => r.includes('数据联动') && r.includes('监听字段')), refs.join('|'));
  assert(refs.some((r) => r.includes('入参 amt')), refs.join('|'));
  assert(refs.some((r) => r.includes('回写目标字段')), refs.join('|'));
  assert(refs.some((r) => r.includes('公式字段')), refs.join('|'));
  assert(refs.some((r) => r.includes('表单逻辑')), refs.join('|'));
});

test('renameFieldKeyReferences 同步迁移引用', () => {
  const state = {
    fields: [
      { id: 'f1', key: 'amount', label: '金额', type: 'number' },
      { id: 'f2', key: 'total', label: '合计', type: 'formula', options: { expression: '{amount} * 2' } },
    ],
    dataSources: [
      { id: 'ds1', name: '税率查询', watchFields: ['amount'], paramMapping: { amt: '${form.amount}' }, resultMapping: { rate: 'amount' } },
    ],
    logic: { visible: [{ ifRules: { filters: [{ conditions: [{ property: 'amount' }] }] } }] },
  };
  const count = fieldRefs.renameFieldKeyReferences(state, 'amount', 'applyAmount');
  assert(count > 0, '应返回迁移数量');
  assertEq(state.dataSources[0].watchFields[0], 'applyAmount');
  assertEq(state.dataSources[0].paramMapping.amt, '${form.applyAmount}');
  assertEq(state.dataSources[0].resultMapping.rate, 'applyAmount');
  assert(state.fields[1].options.expression.includes('{applyAmount}'), state.fields[1].options.expression);
  assert(JSON.stringify(state.logic).includes('applyAmount'), JSON.stringify(state.logic));
});

console.log('\nmonitorMetrics');
test('formatDurationMinutes 与 formatRate 格式化', () => {
  assertEq(monitorMetrics.formatDurationMinutes(0), '0 分钟');
  assertEq(monitorMetrics.formatDurationMinutes(12.34), '12 分钟');
  assertEq(monitorMetrics.formatDurationMinutes(3.5), '3.5 分钟');
  assertEq(monitorMetrics.formatDurationMinutes(125), '2 小时 5 分');
  assertEq(monitorMetrics.formatRate(98.456), '98.5%');
  assertEq(monitorMetrics.formatRate(undefined), '-');
  assert(monitorMetrics.METRIC_TIPS.autoPassRate.includes('自动通过率'), monitorMetrics.METRIC_TIPS.autoPassRate);
});

test('buildTrendBars 按最大值归一化柱高', () => {
  const bars = monitorMetrics.buildTrendBars([
    { date: '2026-12-17', startedCount: 10, completedCount: 5 },
    { date: '2026-12-18', startedCount: 0, completedCount: 0 },
  ]);
  assertEq(bars.length, 2);
  assertEq(bars[0].startedHeight, 100);
  assertEq(bars[0].completedHeight, 50);
  assertEq(bars[0].shortDate, '12-17');
  assertEq(bars[1].startedHeight, 0);
});

test('buildMonitorAlerts 生成积压告警', () => {
  assertEq(monitorMetrics.buildMonitorAlerts({ runningOverdueCount: 0, triggerErrorCount: 0 }).length, 0);
  const alerts = monitorMetrics.buildMonitorAlerts({ runningOverdueCount: 2, triggerErrorCount: 3, triggerDeadLetterCount: 1 });
  assertEq(alerts.length, 2);
  assert(alerts[0].message.includes('2 个在途逾期'), alerts[0].message);
  assert(alerts[1].message.includes('死信 1 条'), alerts[1].message);
});

test('sortNodeDurations 按平均耗时倒序', () => {
  const sorted = monitorMetrics.sortNodeDurations([
    { nodeKey: 'a', avgDurationMinutes: 5 },
    { nodeKey: 'b', avgDurationMinutes: 30 },
  ]);
  assertEq(sorted[0].nodeKey, 'b');
});

console.log('arithmetic');
test('evalArithmetic 求值数字与四则运算', () => {
  assertEq(arithmetic.evalArithmetic(0.5), 0.5);
  assertEq(arithmetic.evalArithmetic('1/3'), 1 / 3);
  assertEq(arithmetic.evalArithmetic('(1+1)/4'), 0.5);
  assertEq(arithmetic.evalArithmetic(' 2 * 3 + 4 '), 10);
  assertEq(arithmetic.evalArithmetic('-0.25'), -0.25);
});
test('evalArithmetic 拒绝任意代码与非法表达式', () => {
  assert(Number.isNaN(arithmetic.evalArithmetic('window.alert(1)')), '标识符应被拒绝');
  assert(Number.isNaN(arithmetic.evalArithmetic('1; fetch("http://x")')), '分号与函数调用应被拒绝');
  assert(Number.isNaN(arithmetic.evalArithmetic('1/0')), '非有限结果应返回 NaN');
  assert(Number.isNaN(arithmetic.evalArithmetic('')), '空表达式应返回 NaN');
  assert(Number.isNaN(arithmetic.evalArithmetic('1+')), '不完整表达式应返回 NaN');
});

console.log('codeField');
test('validateCodeFormat 中文/空格/非法开头被拒，合法编码通过', () => {
  assert(codeField.validateCodeFormat('matrix_a1') === '', '合法编码应通过');
  assert(codeField.validateCodeFormat('Matrix-A1') === '', '中划线应允许');
  assert(codeField.validateCodeFormat('') !== '', '空值应被拒');
  assert(codeField.validateCodeFormat('1abc') !== '', '数字开头应被拒');
  assert(codeField.validateCodeFormat('a b') !== '', '空格应被拒');
  assert(codeField.validateCodeFormat('矩阵') !== '', '中文应被拒');
});
test('generateCode / deriveCodeFromName 产出符合规则的编码', () => {
  assert(codeField.validateCodeFormat(codeField.generateCode('flow')) === '', '自动生成编码应合法');
  assert(codeField.generateCode('flow').startsWith('flow_'), '应带前缀');
  assert(codeField.deriveCodeFromName('Leave Balance', 'ds_') === 'ds_leave_balance', '英文名应推导可读编码');
  assert(codeField.validateCodeFormat(codeField.deriveCodeFromName('查询假期余额', 'ds_')) === '', '中文名应退化为合法自动编码');
});
test('extractDataSourceParams 从 SQL 与 HTTP 配置中识别入参', () => {
  const sql = codeField.extractDataSourceParams({ dsType: 'SQL_QUERY', configJson: '{"sql":"SELECT a FROM t WHERE id=:userId AND d=:deptId::text"}' });
  assertEq(sql.map((p) => p.key).join(','), 'userId,deptId');
  const http = codeField.extractDataSourceParams({ dsType: 'HTTP_API', configJson: '{"url":"https://x/y?a=${amount}","headers":{"X-Token":"${token}"}}' });
  assertEq(http.map((p) => p.key).join(','), 'amount,token');
  assertEq(codeField.extractDataSourceParams(null).length, 0);
});
test('extractJsonKeys 提取顶层与一层嵌套字段', () => {
  const keys = codeField.extractJsonKeys('[{"erpOrderNo":"PO1","amount":1,"buyer":{"name":"n"}}]');
  assert(keys.includes('erpOrderNo') && keys.includes('buyer.name'), '应包含顶层与嵌套字段');
  assertEq(codeField.extractJsonKeys('not json').length, 0);
});
test('CODE_FIELD_HELP 覆盖全部编码字段说明且为中文三段式', () => {
  ['processKey', 'matrixCode', 'dsCode', 'outputColKey', 'paramKey', 'returnKey', 'fieldKey', 'beanName', 'scope'].forEach((k) => {
    assert(typeof codeField.CODE_FIELD_HELP[k] === 'string' && codeField.CODE_FIELD_HELP[k].length > 20, `${k} 应有说明`);
  });
});

console.log(`\n${passed} passed, ${failures.length} failed`);
if (failures.length) {
  process.exit(1);
}
