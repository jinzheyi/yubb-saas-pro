# 平台端「表单构建」(@form-create/designer) 深度调研 —— 对租户端流程设计器组件库的借鉴

> 日期：2026-12-19
> 调研对象：`shengyu-ui-platform-vue3` 的「表单构建」页面（`src/views/infra/build/index.vue`），内核为 **@form-create/designer 3.4.0**（node_modules 内含完整 src 源码，本文结论均基于源码级阅读）
> 对照物：租户端流程设计器「表单设计」页使用的 **Everright formEditor 定制版**（`shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/`）
> 结论先行：**不建议更换内核**（两套数据模型不兼容），建议**移植其 6 项设计思想**，其中「字段 Key 治理」和「声明式属性面板」两项可低成本落地，收益最大。

---

## 一、@form-create/designer 的架构拆解

### 1.1 核心哲学：一切皆规则（Rule）

每个组件 = 一个独立的规则文件（`src/config/rule/*.js`，共 41 个），统一导出一段"自描述"对象：

```js
// config/rule/input.js
export default {
  menu: 'main',          // 属于哪个组件库分组
  icon: 'icon-input',    // 库面板图标
  label: '输入框',        // 展示名
  name: 'input',         // 类型标识
  input: true,           // 是否产出表单数据（字段）
  event: ['blur', 'focus', 'change', 'input', 'clear'],  // 声明该组件可绑定的事件
  validate: ['string', 'url', 'email'],                  // 声明支持的校验器
  rule({ t })  { ... },  // 拖入画布时生成初始 JSON 规则
  props(_, { t }) { ... } // ★ 属性面板本身也是一段表单规则（声明式）
};
```

**关键设计：属性面板是"用表单描述表单"**。`props()` 返回的不是手写模板，而是一段声明式表单规则（`type: 'switch' | 'select' | 'inputNumber'...`），由通用 PropsInput 渲染器统一渲染。新增一个组件只需要写一个文件，不改任何面板代码。

### 1.2 组件库菜单系统

`config/menu.js` 只定义 4 个分组：**基础组件 / 子表单组件 / 辅助组件 / 布局组件**。菜单内容不是静态的——FcDesigner 暴露了完整的运行时 API：

| API | 作用 |
|---|---|
| `addMenu(config)` | 动态新增一个组件库分组（可插到最前） |
| `appendMenuItem(name, item)` / `setMenuItem` / `removeMenuItem` | 向分组增删组件项 |
| `addComponent(component \| component[])` | 注册自定义组件规则，自动挂到对应菜单 |
| `mergeOptions(options)` | 运行时合并全局配置（如隐藏某个属性面板 Tab） |
| `getRule()` / `setRule()` | 读写画布 JSON |
| `fieldReadonly` | 锁定字段 Key 不可编辑（下发表单场景） |

这意味着"**组件库是插件化的**"：业务方可以在不改设计器源码的前提下注入自己的业务组件。

### 1.3 字段 Key 治理（FieldInput.vue）——与我们最近的工作直接相关

`FieldInput` 组件（属性面板的字段标识输入框）做了 4 件事：

1. **自动生成**：append 位置的"魔法棒"按钮一键生成唯一 Key；
2. **全画布重复检测**：`checkValue()` 在 blur 时遍历所有兄弟及子表单字段，重名直接拦截并回滚，报错信息带冲突字段名；
3. **一键复制**：Key 旁的复制图标（我们刚做过 code 字段易用性改造，这里是更进一步的交互范式）；
4. **子表单感知**：`getSubFieldChildren()` 递归取子表单/明细表内部字段参与查重——嵌套容器里的字段也在治理范围内。

### 1.4 高级配置面板（全部声明式挂载）

| 组件 | 能力 |
|---|---|
| `EventConfig` | 按组件声明的事件列表可视化绑定事件/钩子，内嵌 FnEditor 函数编辑器 |
| `FetchConfig` | 远程数据源配置（接口地址/请求方式/参数映射）+ **试运行预览（带耗时和成功/失败标签）** |
| `Validate` | 校验规则面板：按组件声明的 validate 类型动态给出选项（必填/格式/自定义） |
| `Struct` | JSON 结构直编辑（面向高级用户逃生舱） |
| `JsonPreview` | 实时 JSON 预览 |
| `ValueInput` | 变量/常量双模式取值输入 |
| `tableForm` / `subForm` / `group` | 明细表/子表单/分组的容器组件体系 |
| `AiPanel` | AI 生成表单面板（含 Markdown 渲染） |
| 操作记录 | `addOperationRecord()` 内置 undo/redo |

### 1.5 拖拽与渲染内核

- `DragBox` / `DragTool`：统一的拖拽包装（放置指示、选中框、复制/删除浮层）；
- 渲染内核 `@form-create/element-ui`：画布渲染与**运行时渲染是同一套**（设计态规则 JSON = 运行时渲染规则），不存在"设计器一套、渲染另一套"的双轨问题。

---

## 二、租户端现状对比（Everright formEditor 定制版）

### 2.1 我们的优势（不应丢掉）

1. **业务组件远强于 form-create**：`FormTypes/` 下 27 个组件中有一批 form-create 没有的深业务组件——`SelectUser` / `SelectDepart` / `SelectRole` / `SelectDict` / `RelateProcess`（关联流程）/ `SerialNo`（流水号）/ `MoneyCapital`（金额大写）/ `Formula`（计算公式）/ `Signature`（手写签名）/ `SystemField`（系统字段）/ `Iframe` / `Region`（地区）；
2. **与流程引擎深度联动**：表单字段直接供条件分支/审批矩阵/前后置处理器读取（`extractFormFieldGroups`），有「字段与流程引用总览」「表单模板库」「同步至流程设计器」等流程专属能力，form-create designer 完全没有；
3. 双端适配（pc/mobile 双渲染器）、`useHistory` 撤销重做、明细表/多布局容器（Grid/Inline/Table/Tabs/Collapse/Subform）都已具备。

### 2.2 短板（form-create 正好补齐的方向）

1. **属性面板单体化**：`Panels/Config/components/PropsPanel.vue` 达 **1161 行**，各组件的属性配置以 `checkTypeBySelected(...)` 条件块散落在一个巨型文件里。新增组件要同时改 3 处：`componentsConfig.js`（库清单）+ `FormTypes/<X>/`（渲染器）+ `PropsPanel.vue`（条件块）。**组件定义没有"自描述"，面板没有"通用渲染器"**；
2. **字段 Key 治理薄弱**：PropsPanel 有 key 输入（约 93 行处）但没有全画布重复检测、没有自动生成按钮、没有与"字段引用总览"联动的改名预警——而字段 Key 正是流程条件分支的引用锚点（我们上周刚经历过 code 字段易用性改造，痛点真实存在）；
3. **数据源配置缺试运行**：已有 `DataSourceEnhanceModal`，但没有 FetchConfig 式的"配置后立刻试跑、看返回结构和耗时"的验证闭环；
4. **组件库清单是纯静态数组**：`fieldsConfig`（774 行）一次性写死，无运行时注册 API，租户自定义组件进不了库。

---

## 三、可借鉴设计清单（按投入产出排序）

### P0-1 字段 Key 治理闭环（借鉴 FieldInput.vue，成本：低）

- 在 PropsPanel 的字段 Key 输入上加：一键自动生成（`field_` + 随机串，按语义前缀更好）、blur 时全画布查重（含明细表子字段，抄 `getSubFieldChildren` 思路）、一键复制；
- **加分项**：查重/改名时联动已有的 `extractFormFieldGroups` + `scanNodeFieldRefs`（FormDesign.vue 已实现引用扫描），改名前弹窗提示"该字段被 N 个流程节点引用"，给出"同步更新引用"选项——这一步 form-create 都没有，是我们能超越它的地方。

### P0-2 属性面板 Schema 化（借鉴 props() 规则，成本：中，收益最大）

- 为 formEditor 引入一个通用 `PropsSchemaRenderer`：接受声明式 schema（`{ field, label, widget: 'switch'|'select'|'number'|'fieldKey'..., options }`）渲染配置项；
- 每个组件类型自带 `propsSchema`（可以先从 PropsPanel 1161 行里抽取公共段：label/宽度/占位/禁用/必填等约 60% 是全类型通用的）；
- 渐进式迁移：新组件一律用 schema，存量组件按类型逐步抽取；PropsPanel 最终只保留"渲染器 + 少量特化插槽"；
- 终态：新增一个业务组件 = `componentsConfig.js` 加一条 + `FormTypes/<X>/pc.vue` 渲染器 + 组件文件内声明 `propsSchema`，**不再改 PropsPanel**。

### P1-1 组件库运行时注册 API（借鉴 addComponent/addMenu，成本：中）

- 把 `fieldsConfig` 从静态数组改为 store 化：暴露 `registerFormFields(group, items)` / `unregister`；
- 内置组件启动时注册一次；为后续「业务对象字段」「第三方连接器字段」进库留口子（与流程引擎的 OpenAPI/触发器生态呼应）。

### P1-2 数据源试运行预览（借鉴 FetchConfig，成本：中）

- 在 `DataSourceEnhanceModal` 增加"测试请求"：调用后展示状态标签 + 耗时 + 返回 JSON 预览（前 50 行），帮助配置者确认字段路径映射正确，减少"配置时看不出来、发起流程时才发现取错字段"的返工。

### P2（远期跟踪）

- **AI 生成表单**（AiPanel）：结合我们的免密钥大模型能力（WorkBuddy cloud-service），输入一句话业务描述生成初稿表单字段，可作为亮点功能；
- **JSON 逃生舱**：给管理员加"高级 JSON 直编辑"入口（我们有导入/导出，可加结构预览 + 校验提示）；
- 事件/联动可视化配置：form-create 的 EventConfig + FnEditor 思路可对接我们已有的全局联动（lifecycleHooks），把 JS 条件写成受控 DSL。

### 明确不借鉴的部分

- **不换渲染内核**：form-create 的 rule JSON 与我们的 `formStructure` 数据模型完全不同，存量表单/流程数据迁移成本巨大，且会丢掉业务组件与流程联动；
- **不引入其拖拽内核**（DragBox/DragTool）：Everright 已有 DragGable.jsx 与插入插件，工作正常；
- 平台端「表单构建」保持现状即可：它服务于 infra 低代码场景，与流程表单是两个定位，不建议强行统一。

---

## 四、落地路线建议

| 阶段 | 内容 | 验收标准 |
|---|---|---|
| W1 | P0-1 字段 Key 治理（查重/自动生成/复制/引用预警） | 重名字段无法保存；改名弹出引用影响列表 |
| W2~W3 | P0-2 PropsSchemaRenderer + 通用段抽取 | 新增组件零 PropsPanel 改动；存量组件迁移 ≥50% |
| W4 | P1-1 注册 API store 化 + P1-2 数据源试运行 | 自定义组件可进库；数据源可试跑看结果 |

风险提示：P0-2 属于结构性重构，务必保持每个类型的 `options` 数据结构不变（只改"怎么编辑"，不改"存什么"），否则会破坏存量表单回显；迁移以类型为单位灰度，每迁一个类型跑一次回显回归。

---

## 五、落地记录：动态选项数据源（2026-12-19 当日落地，P1 提前完成）

针对"下拉框只能配固定值、无法接内外部系统 API"的核心痛点，借鉴 form-create FetchConfig 思想并复用租户端已有的数据源注册中心（`/bpm/datasource/*`，后端代理执行外部 API），**下拉类组件动态选项已全链路落地**：

### 5.1 实现清单

| 文件 | 改动 |
|---|---|
| `packages/hooks/use-options-source/index.js`（新增） | 动态选项加载器：模块级 reactive 缓存（60s TTL，同表单多实例共享一次请求）、响应结构归一化（数组/{list}/{records}/{data}）、label/value 字段映射（可手填，留空自动探测 label/name/title、value/id/code）、`testDynamicOptions` 供配置面板试跑、失败降级为空列表不阻塞填单 |
| `packages/hooks/use-props/index.js` | `select / radio / checkbox / cascader` 四类组件接入：`options.optionSource === 'datasource'` 时选项走数据源实时拉取；额外透出 `optionsLoading / optionsError` |
| `formEditor/.../DataComponent1.jsx` | 数据录入弹窗新增「选项来源」切换（固定选项 / 数据源 API）+ 数据源选择 + 文案/取值字段映射 + **测试取数即时预览（对齐 form-create FetchConfig 的"配置即可试跑"体验）**；老表单缺省 static 完全向后兼容 |
| `packages/hooks/use-options-source` | 关键修复：缓存条目必须取回 reactive 代理再做变更（直接用原始对象变更会绕过响应式，computed 永不重算——E2E 实测踩坑） |

### 5.2 全链路 E2E 验证（playwright + Chrome）

1. 设计器：插入下拉框 → 数据录入 → 切"数据源（API）" → 选择 SQL_QUERY 数据源 → 测试取数预览「文案→值」映射 7 条 ✓
2. 发布 → 发起流程页：下拉框实时拉取数据源，展开即见 7 个部门选项 ✓
3. 回归：sfc-check 197/0、bpm-utils 35/35 ✓
4. 演示数据：`e2e_dept_options` 数据源（SQL 查 system_dept）+ 请假审批流程已带"所属部门(DS)"动态下拉示例，可直接体验

### 5.3 已知边界与后续

- `cascader` 数据源模式目前仅支持单层（树形需数据源返回 children 结构，后续按需扩展）；
- 条件分支的选项枚举（HandlerRuleDialog）仍读静态 `data`：动态模式下降级为手输值——后续可让条件分支同样从数据源拉选项；
- 数据源被删除后，已提交实例的值原样保留展示，不影响历史数据；
- 下一步（本报告 P0 项）：字段 Key 治理闭环、属性面板 Schema 化仍按路线推进。

| 主题 | 路径（`shengyu-ui-platform-vue3/node_modules/@form-create/designer/src/`） |
|---|---|
| 组件规则范例 | `config/rule/input.js`（最简）、`config/rule/tableForm.js`（容器） |
| 菜单分组 | `config/menu.js` |
| 扩展 API | `components/FcDesigner.vue` L855~960（addMenu/addComponent/...） |
| 字段 Key 治理 | `components/FieldInput.vue` |
| 事件/函数 | `components/EventConfig.vue`、`FnEditor.vue`、`FnInput.vue` |
| 远程数据源+试运行 | `components/FetchConfig.vue` |
| 校验面板 | `components/Validate.vue` |
| 属性面板通用渲染 | `components/PropsInput.vue` |
| AI 面板 | `components/ai/AiPanel.vue` |
| 平台端使用页 | `shengyu-ui-platform-vue3/src/views/infra/build/index.vue` |

租户端对照文件：

| 主题 | 路径（`shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/`） |
|---|---|
| 组件库清单 | `componentsConfig.js`（fieldsConfig，774 行） |
| 属性面板（单体） | `components/Panels/Config/components/PropsPanel.vue`（1161 行） |
| 业务组件渲染器 | `components/FormTypes/<Type>/{pc,mobile}.vue` |
| 布局容器 | `components/Layout/`（Grid/Inline/Table/Tabs/Collapse/Subform） |
| 撤销重做 | `index.vue`（useHistory） |
| 字段引用扫描 | `shengyu-ui-admin-vue3/src/views/bpm/flow/create/components/FormDesign.vue`（scanNodeFieldRefs） |

---

## 附录 B：最新版对比调研（form-create 3.3.6 / designer 3.6.0，2026-11 源码）

> 源码已 clone 至 /tmp/form-create-latest（runtime）与 /tmp/form-create-designer-latest（designer element-ui 包）。

### 与本地 3.4.0 的差异（对表单设计器有借鉴价值的）

| 新特性 | 内容 | 借鉴状态 |
|---|---|---|
| StructTree 结构树 | 组件库新增「结构树」标签页：全画布字段树形总览 + 拖拽排序 + 节点右键（复制/加子级/删除）+ 点击定位选中 | ✅ 已落地完整版：工具栏「结构树」弹窗（树形总览 / 搜索 / 拖拽排序与跨容器移动 / 点击定位选中 / 重复 key 标红） |
| FieldInput 全画布查重 | getSubFieldChildren 递归子表单收集字段；checkFieldUnique 设计器级开关；改名触发 changeField 事件 | ✅ 已落地：blur 全画布查重（含明细/子表单）、一键生成、引用同步确认 |
| FormLabel | 画布标题 Cmd/Ctrl+点击切换显示 field key；标题带 warning 图标提示引用 | ✅ 已落地：Ctrl/Cmd+点击字段切换显示 key（经 Selection 遮罩拦截，重复 key 标红） |
| OptionsTextInput | 选项以文本（label:value 每行一条）批量编辑 | ⏳ 候选：批量粘贴初始化选项 |
| buttonGroup 组件 | 按钮组容器组件 | 与流程表单场景无关 |

FetchConfig（数据源拉取配置）3.4.0 → 3.6.0 无变化；我们的动态选项实现（数据源注册中心 + 服务端代理 + 测试取数预览）在「接内外部 API」能力上已超出其 Fetch（它只支持前端直连 URL + 前端配置 headers/cookies，有跨域与密钥暴露问题）。

### 本日新增落地（详见工作日志 17:30 条目）
1. **P0-1 字段 Key 治理闭环**：一键生成 / 全画布查重（含子表单）/ 实时重复提示 / 字段总览弹窗（引用统计 + 重复标红）。
2. **条件分支选项枚举接数据源**：新增共享解析器 fieldValueOptions.ts（静态/字典/数据源三合一），ConditionBuilder 两种模式的值控件接入；数据源字段在条件值下拉自动出选项（可搜索、可手输兜底）。
3. **完整版结构树面板**（18:xx 落地）：新增 `formEditor/components/Panels/StructTree.vue` + 工具栏「结构树」入口。树形总览全画布（含明细表/栅格列/表格单元格/Tab 等容器层级）、按标题/标识/类型搜索过滤、拖拽同级排序 + 字段跨容器移动（与画布 DragGable.handleAdd 同口径重建 context 与字段登记，支持撤销）、点击节点定位并选中画布元素（Selection 根节点新增 `data-er-id` 锚点）、重复 key 标红。
4. **画布 Ctrl/Cmd+点击显示字段标识**（18:xx 落地）：新增 `FormLabelKey.jsx` 接入画布 el-form-item label 槽（isShowLabel=false 时不接管）；由于画布字段被 Selection 遮罩覆盖，切换动作挂在 Selection 点击处理（Ctrl/Cmd+点击字段任意处切换该字段标题⇄标识，状态存 `state.showKeyIds`）；重复 key 标红。E2E 实测：macOS Cmd 切换/切回/普通点击选中均正常。
5. **分支级条件摘要值枚举翻译**（19:xx 落地）：fieldValueOptions.ts 新增 `formatFieldValue`（选项/字典/数据源值 → 选项文案，多值逗号分隔逐个映射，无匹配原样展示）；branch.vue / mergeBranch.vue 画布卡片条件摘要 `toText` 接入——卡片从「所属部门 = 2038803971566743553」变为「所属部门(DS)等于软件研发事业部」。E2E 实测：DS 字段条件值下拉出 7 个部门选项，保存后卡片摘要显示选项文案。
6. **门禁脚本修复**：`scripts/ci-bpm-gate.sh` 第 44 行 echo 串中混入 U+FFFD 乱码字节，导致 bash 把 `$BUILD_OUT_DIR\ufffd` 当未定义变量直接退出；已改写为 ASCII 括号。另 `.gitignore` 补充 `.workbuddy/`（工作区记忆不入库）。
7. **数据源全面打磨**（20:xx 落地，对标 Postman 参数编辑器 / Dify 变量插入 / 宜搭自动列映射）：
   - **core 执行器 HTTP 增强**（shengyu-core，本地 install）：`queryParams` 结构化 Query 参数、`bodyMode=kv|raw`（POST 键值对或 JSON 模板）、`responsePath` 出参路径逐级下钻（取不到给友好报错）、`paramDefaults` 入参默认值（来源=系统变量 `${sys.userId}/${sys.userNickname}/${sys.tenantId}` 或固定值，调用方无需传值）。API 级验证 8 项语义全过，旧配置（url+headers）完全向后兼容。
   - **配置端重写**：HTTP 数据源配置改 Postman 式三区（Query 参数 / Body 参数 / 请求头 tabs）；参数值输入旁「变量」下拉（入参引用 + 系统变量，自定义输入模式下支持系统字段选择）；「返回数据路径」输入；「入参默认值」表（调用方传入 / 系统变量 / 固定值）；试跑区区分调用方参数与默认值参数（自动生效提示）。新组件 `ParamRowsEditor` + `VarInsertDropdown`。
   - **引用端重塑**：表单设计器「文案字段/取值字段」改名「选项文字/选项值」，选数据源后自动拉取候选列，改为带示例值的下拉选择（如 `label（示例：软件研发事业部）`，可手输兜底）；映射预览文案改为「看到『X』，提交保存『Y』」；`use-options-source` 增加 `dsResponsePath` 与 `fetchDsColumns` 共享能力；`extractDataSourceParams` 同步识别新配置。
   - E2E：配置端（新区块渲染 / 变量插入 / 试跑 / 保存 / 编辑回显）与引用端（列下拉带示例值 / 新文案预览）全部实测通过。
8. **数据源参数优先级修复 + 语义标注**（21:xx 落地，用户反馈「请求参数与入参默认值疑似重复、系统变量语义不明」）：
   - **发现并修复真实缺陷**：core 执行器原顺序 `applyParamDefaults(enrichContextParams(params))` 导致 `enrichContextParams` 的自动注入（userId/tenantId=当前登录用户/租户，putIfAbsent）抢在参数默认值之前，「入参默认值」给 `userId`/`tenantId` 配置的默认值**永远不生效**。修复为「默认值先应用、上下文注入后兜底」，最终取值优先级：**调用方显式传参 > paramDefaults 默认值 > 系统自动兜底（userId/tenantId）**。API 级 4 项实测闭环（deptId 默认 888 ✓ / userId 默认 999 ✓ / 调用方传 777 优先 ✓ / 无默认值自动兜底登录用户 ✓）。
   - **系统变量语义确认**：`${sys.userId}/${sys.userNickname}` = **当前触发取数的登录用户**（表单联动场景=正在填单/查看的人：发起人填单时即发起人，审批环节即当前审批人；触发器场景=执行流程操作的用户），**不是固定"流程发起人"**；`${sys.tenantId}` = 当前登录用户所属租户。如需"流程发起人"语义需后续在 core 引入流程实例上下文变量（候选 `${sys.startUserId}`）。
   - **页面标注**：「入参默认值」改名「入参定义」（tip 讲清与「请求参数」的分工：请求参数=每次请求发什么，入参定义=登记对外入参+兜底来源）；「请求参数」tip 重写为三种取值方式（固定值/入参引用/系统变量）与优先级；来源下拉三个选项带二级说明（调用方传入=映射传值、系统变量/固定值=兜底默认值）；系统变量下拉与「变量」插入下拉每个变量带语义说明行（VarInsertDropdown 支持 desc）；SQL 区与接口地址提示补充取值优先级说明。
   - **构建陷阱记录**：`mvn package -pl shengyu-server`（无 `-am`）会从本地仓库解析到**过期的 shengyu-module-bpm-biz 旧包**（12-18 版，testExecute 内联旧逻辑、无 paramDefaults），导致运行时行为与源码不符且极难排查；正确做法：改模块后先 `mvn install -pl <module>`（或打包用 `-am`），打包后务必 `unzip -l` 校验 fat jar 内嵌模块包的日期。
9. **流程上下文系统变量 + 全链路字段语义标注**（22:xx 落地，用户要求补「流程发起人」语义并全面标注）：
   - **core 新增 `BpmSystemVars` 变量清单**：`${sys.userId}/${sys.userNickname}/${sys.tenantId}`（登录上下文内置）+ `${sys.startUserId}/${sys.startUserNickname}/${sys.processInstanceId}`（流程上下文注入）。执行器新增 4 参 execute（sysContext），resolveSystemVar 对任意 `${sys.<key>}` 按 sysContext 解析；**未提供时占位符保持原样，不静默给错值**。
   - **语义确认**：当前用户=触发取数的登录用户（填单人/审批人）；流程发起人=实例创建人；发起单（实例未创建）由调用方按"发起人=当前登录用户"提供（对齐 BpmLifecycleHookDispatcher 既有 startUserId 语义）。
   - **业务链路**：触发器动作 DataSourceTriggerAction 直接从 Execution.bpmInstance 取发起人构建 sysContext（免二次查库）；运行态 `/bpm/datasource/execute` 接受可选 `processInstanceId`（审批详情页经 `setDataSourceRuntimeContext` 注入，发起单清空上下文）；发起人解析三级兜底：引擎运行态实例 → 归档实例 → 业务侧 `sy_bpm_instance_ext_info`（引擎逻辑删除归档数据时兜底），姓名缺失补查 AdminUserApi；实例不存在明确 404。API 实测：带实例ID（归档实例）发起人+实例ID 解析 ✓、不带实例ID发起人=当前用户且实例ID占位符原样 ✓、不存在实例 404 ✓。
   - **前端**：use-options-source 增加运行时上下文（setDataSourceRuntimeContext / clearDataSourceRuntimeContext，缓存键含实例ID避免串实例）；宿主接入 approvalDetailItem / ViewProcessDialog（含关闭清理）/ ItemDrawer（发起单清空）；数据源弹窗 SYSTEM_VARS 扩至 6 个变量（每个带语义 desc，入参定义系统下拉与变量插入下拉自动继承）；试跑区标注"试跑按发起单语义模拟"。
   - **再发现并修复一个真实缺陷（数据源删除撞唯一键）**：uk(tenant_id, ds_code, deleted) 导致同编码「删了再建再删」第二次删除必然 DuplicateKeyException 500。修复：逻辑删除前先把 ds_code 加 `_del_<id>` 唯一后缀。建删建删回归两轮 ✓。
   - **字段语义标注全量覆盖**：条件构建器（分组模式 + 扁平模式：组内且/组间或、字段来源、数据源选项枚举、可手输兜底）；参数映射编辑器（映射规则说明条 + 7 个系统变量各带语义：instanceId/startUserId/startUserName/operatorId/operatorName/nodeName/actionType）；触发器「绑定数据源」与「参数映射」提示（与数据源入参定义的默认值联动关系）；结构树弹窗（搜索/拖拽/定位/重复标红/未设置标识指引）；DataComponent1「选项文字/选项值」标签问号（JSX v-slots label 插槽）；「字段标识」「画布 Ctrl 显示标识」「FlowFieldSelect 自定义变量警告」此轮前已完善。
   - **遗留候选**：JS 增强 callDataSource 未传 processInstanceId（低优先）；触发器系统变量命名 startUserName 与数据源 startUserNickname 并存（历史兼容，UI 已注明等价语义）。
