/**
 * 编码类字段的统一规则与文案（流程设计器 / 表单设计器 / 流程管理页共用）。
 *
 * 处理原则：
 *  1. 能选不填：系统里已存在的对象一律下拉选择；
 *  2. 能自动生成不手填：纯技术标识由系统生成，默认只读，可点「自定义」展开；
 *  3. 必须手填的加四件套：说明 + 实时格式校验 + 唯一性校验 + 一键复制；
 *  4. 开发者专用字段一律折叠并标明适用角色。
 */

/** 通用技术标识：字母开头，字母 / 数字 / 下划线 / 中划线，2~50 位 */
export const CODE_PATTERN = /^[A-Za-z][A-Za-z0-9_-]{1,49}$/;

export const CODE_RULE_TEXT = '以英文字母开头，仅可使用字母、数字、下划线，长度 2~50 位，不包含空格与中文';

/** 校验编码格式；合法返回空串，否则返回中文原因 */
export function validateCodeFormat(value) {
  const v = String(value ?? '').trim();
  if (!v) return '不能为空';
  if (/\s/.test(v)) return '不能包含空格';
  if (/[\u4e00-\u9fa5]/.test(v)) return '不能包含中文';
  if (!CODE_PATTERN.test(v)) return CODE_RULE_TEXT;
  return '';
}

/** 生成易读的自动编码：前缀 + 6 位随机串（小写字母数字），如 matrix_k3f9q2 */
export function generateCode(prefix = 'item') {
  let suffix = '';
  const seed = Date.now().toString(36).slice(-3);
  for (let i = 0; i < 6; i += 1) {
    suffix += Math.floor(Math.random() * 36).toString(36);
  }
  return `${String(prefix || 'item').replace(/[^a-z0-9_]/gi, '').toLowerCase() || 'item'}_${seed}${suffix}`.slice(0, 50);
}

/** 由中文名称推导一个可读的编码（无拼音库时退化为 generateCode） */
export function deriveCodeFromName(name, prefix) {
  const base = String(name || '')
    .trim()
    .replace(/[^A-Za-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .toLowerCase();
  if (base && CODE_PATTERN.test(`${prefix || ''}${base}`)) {
    return `${prefix || ''}${base}`;
  }
  return generateCode(prefix || 'item');
}

/** 从数据源配置中提取入参名，供「参数映射」下拉使用 */
export function extractDataSourceParams(ds) {
  if (!ds) return [];
  let config = ds.configJson;
  if (typeof config === 'string') {
    try {
      config = JSON.parse(config);
    } catch {
      config = {};
    }
  }
  const cfg = config || {};
  const keys = new Set();
  if (ds.dsType === 'SQL_QUERY' && cfg.sql) {
    // 命名参数 :name（排除 :: 类型转换与数字）
    const re = /(^|[^:\w]):([A-Za-z_][A-Za-z0-9_]*)/g;
    let m = re.exec(String(cfg.sql));
    while (m) {
      keys.add(m[2]);
      m = re.exec(String(cfg.sql));
    }
  }
  if (ds.dsType === 'HTTP_API') {
    // URL、请求头、Query/Body 参数、JSON 模板中的 ${name}
    const texts = [cfg.url, cfg.bodyTemplate];
    if (cfg.headers && typeof cfg.headers === 'object') {
      Object.values(cfg.headers).forEach((v) => texts.push(String(v)));
    }
    (cfg.queryParams || []).forEach((p) => p && texts.push(String(p.value ?? '')));
    (cfg.bodyParams || []).forEach((p) => p && texts.push(String(p.value ?? '')));
    texts.forEach((t) => {
      const re = /\$\{([A-Za-z_][A-Za-z0-9_]*)\}/g;
      let m = re.exec(String(t || ''));
      while (m) {
        keys.add(m[1]);
        m = re.exec(String(t || ''));
      }
    });
    // 已配置默认值（系统变量/固定值）的入参：调用方无需传值，但保留识别以便展示
    if (cfg.paramDefaults && typeof cfg.paramDefaults === 'object') {
      Object.keys(cfg.paramDefaults).forEach((k) => keys.add(k));
    }
  }
  return Array.from(keys).map((k) => ({ key: k, label: k }));
}

/** 从一段返回示例 JSON 中提取顶层字段名（支持数组取首项、点号路径展开一层） */
export function extractJsonKeys(jsonText) {
  let data;
  try {
    data = JSON.parse(jsonText);
  } catch {
    return [];
  }
  if (Array.isArray(data)) data = data[0];
  if (!data || typeof data !== 'object') return [];
  const keys = [];
  Object.keys(data).forEach((k) => {
    keys.push(k);
    const v = data[k];
    if (v && typeof v === 'object' && !Array.isArray(v)) {
      Object.keys(v).forEach((sub) => keys.push(`${k}.${sub}`));
    }
  });
  return Array.from(new Set(keys));
}

/** 在 textarea 光标处插入文本，并保持焦点与光标位置 */
export function insertAtCursor(textareaEl, text) {
  if (!textareaEl || typeof textareaEl.selectionStart !== 'number') return false;
  const { selectionStart: s, selectionEnd: e } = textareaEl;
  const value = String(textareaEl.value || '');
  textareaEl.value = value.slice(0, s) + text + value.slice(e);
  const pos = s + text.length;
  textareaEl.setSelectionRange(pos, pos);
  textareaEl.focus();
  // 通知 v-model 更新
  textareaEl.dispatchEvent(new Event('input', { bubbles: true }));
  return true;
}

/** 各编码字段的说明文案：统一「是什么 / 什么时候需要 / 示例」三段式 */
export const CODE_FIELD_HELP = {
  processKey: '流程标识是流程在系统中的唯一英文编号，供外部业务系统通过接口发起该流程时使用。系统会自动生成，一般无需修改；创建后不建议更改，否则已对接的接口会找不到流程。',
  matrixCode: '矩阵编码是审批矩阵的唯一英文编号，流程节点通过它引用矩阵。系统会自动生成，一般无需修改；创建后不可更改。',
  dsCode: '数据源编码是数据源的唯一英文编号，表单联动、触发器和处理器通过它调用数据源。系统会自动生成，一般无需修改。',
  outputColKey: '结果列的英文编号由系统根据名称自动生成，仅用于保存数据，无需关心。',
  paramKey: '参数名必须与数据源或接口定义的入参名完全一致，否则对方收不到值。下拉列出的是系统从数据源配置中自动识别的参数；HTTP 接口请填写接口文档约定的参数名。',
  returnKey: '返回字段名是接口返回 JSON 中的字段名，例如返回 {"erpOrderNo":"PO123"} 时填 erpOrderNo。可粘贴一段返回示例，系统会自动列出字段供选择。',
  fieldKey: '字段标识是字段在系统中的唯一英文编号，会被条件分支、审批人、触发器、套打模板等引用。建议用有含义的英文名（如 amount、leaveDays）；修改时系统会提示并同步更新已引用的位置。',
  beanName: '已注册服务是后端开发人员通过 @BpmAction 或 BpmAction 接口登记的业务动作，只能从下拉中选择，不能手工输入。',
  scope: '授权范围决定外部应用可以调用哪些接口：发起流程、查询流程、审批通过、审批驳回。按需勾选，全部勾选相当于 *。',
};
