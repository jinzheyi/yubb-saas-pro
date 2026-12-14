# BPM「表单设计器」全链路调研及全局优化设计文档

> **文档定位**：针对工作流核心基础设施——表单设计器（基于 Everright FormEditor 二次封装：`src/components/flowComponents/packages/formEditor`），完成从**设计态 -> 运行态 -> 流程权限/条件联动 -> 后端接口**的全链路源码级调研；对标 **泛微（Weaver e-cology）/ 钉钉宜搭 / 飞书审批**，梳理现存组件缺陷、待修复 Bug、需扩展的企业级组件及分阶段重构实施路线。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 表单模板管理、绑定溯源与克隆：[form-and-model-global-design.md](./form-and-model-global-design.md)
> - 审批节点附加子表单运行态渲染：[subform-global-design.md](./subform-global-design.md)
> - 发起申请抽屉内表单与上传复用：[launch-center-global-design.md](./launch-center-global-design.md)

---

## 一、大厂（泛微 / 宜搭 / 飞书）表单设计器核心设计范式

1. **组件体系分层清晰（基础 + 业务上下文 + 计算联动 + 复杂明细）**
   - **系统上下文自动带出**：发起人、发起部门、申请时间、自动流水号（如 `CG-20261211-0001`），打开表单即自动填充且只读防篡改。
   - **计算与财务类组件**：公式计算（跨字段四则运算、日期差、明细表列 `SUM/AVG/COUNT`）、金额输入框（千分位展示 + 联动中文大写金额）。
   - **关联类组件**：关联审批单（如报销单关联已通过的出差申请单）、关联系统业务档案（客户/合同/项目）。
   - **明细表（增强子表单）**：支持列级汇总行、列级审批权限（某节点只读/可编辑/隐藏某列）、Excel 导入导出、移动端自动退化为卡片堆叠。
2. **数据字典与主数据选择器体验**
   - 设计器配置字典时，下拉列表必须展示**中文名称 + 编码提示**（如 `性别 (system_user_sex)`），支持关键字模糊搜索，并在选中后在右侧属性面板预览该字典下的枚举项，避免实施人员面对全英文编码“盲选”。
3. **字段标识语义化 & 跨模块协同**
   - 自动生成可读字段 Key（或支持拼音/中文别名），让后续「条件分支」「路由分支」「触发器映射」「打印模板」引用表单字段时一目了然。

---

## 二、现有前后端全链路调研与缺陷清单

### 2.1 现有组件盘点（`componentsConfig.js`）

| 分类 | 已有组件 |
| :--- | :--- |
| **预设字段（9 个）** | 邮箱、手机号、网址、省市区（`region`）、身份证号、员工（`selectUser`）、角色（`selectRole`）、字典（`selectDict`）、部门（`selectDepart`） |
| **基础字段（13 个）** | 单行文本、多行文本、数字、单选框、复选框、下拉框、时间、日期、评分、开关、滑块、富文本、级联框、上传文件、签名 |
| **容器组件（7 个）** | 栅格布局、表格布局、标签页、折叠面板、分割线、子表单（明细表 `subform`）、网页 `iframe` |
| **内置高级能力** | PC / 移动端双端视图切换、同步配置开关（`isSync`）、逻辑控制（`LogicComponent.vue` 显隐/必填/只读规则） |

### 2.2 现存严重缺陷与 Bug（源码实锤）

#### 1. 字典组件（`SelectDict`）下拉显示全英文 & 全量拉取性能差
- **问题位置**：[dict.ts](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/api/bpm/system/dict.ts#L12-L28)、[formEditor/index.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/index.vue#L177-L196)、[PropsPanel.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/components/Panels/Config/components/PropsPanel.vue#L536-L538)
- **根因分析**：
  - `dictListParentApi()` 调用的是 `/system/dict-data/simple-list`（字典**数据**接口），然后去重提取 `item.dictType` 并同时赋值给 `name: type` 和 `code: type`，**导致下拉列表完全显示英文 `dictType`**（如 `bpm_model_category`），没有中文名称！
  - 运行态 `SelectDict/pc.vue` 与 `mobile.vue` 每次切换/渲染都请求全量 `/system/dict-data/simple-list` 再在前端 `.filter(...)`，字典数据量大时性能浪费严重。
  - `PropsPanel.vue` 的字典 `<el-select>` 未开启 `filterable`，字典较多时无法输入关键字搜索。

#### 2. 文件上传组件（`Uploadfile`）环境变量、请求头、响应解析全线错配
- **问题位置**：[Uploadfile/pc.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/components/FormTypes/Uploadfile/pc.vue#L15-L59)、[FormDesign.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/create/components/FormDesign.vue#L8-L10)、[formDetail.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow/nodes/formDetail.vue#L30)
- **根因分析**：
  - **环境变量错误**：代码读取 `import.meta.env.VITE_APP_BASE_API`，但项目 `.env.front` / `.env` 定义的是 `VITE_BASE_URL` 与 `VITE_API_URL`，导致 `VITE_APP_BASE_API` 为 `undefined`，拼接出 `undefined/admin-api/infra/file/upload` 或旧接口 `undefined/v1/oss/upload`。
  - **鉴权头不匹配**：`Uploadfile/pc.vue` L24 使用 `'X-Access-Token': getToken()`，未携带圣钰后端所需的 `Authorization: Bearer ...` 与 `tenant-id`。
  - **返回结构不匹配**：`Uploadfile/pc.vue` L31 解析 `e.response.result.url`，而 `/admin-api/infra/file/upload` 返回标准包装 `{ code: 0, data: "https://..." }`。
  - **DOM 空指针风险**：L55 `element.value.$el.querySelector('.el-upload--picture-card').style.display = 'none'`，当上传类型非 `picture-card` 时直接报错。

#### 3. 组织架构类组件（`SelectDepart` / `SelectUser` / `SelectRole`）体验与扩展不足
- `SelectDepart/pc.vue` 每次挂载调用 `departmentPageApi({ page: 1, pageSize: 99999 })`，无缓存、无关键字过滤、未统一支持「默认选中当前登录人所在部门」。
- `SelectUser` / `SelectRole` 缺少「默认填充当前登录人」选项与常用部门快捷筛选。

#### 4. 子表单/明细表（`SubformLayout.jsx`）缺少明细统计与节点列权限联动
- 仅支持最基础的增删行，**不支持数值列自动合计/平均值统计**（财务报销、采购明细刚需）；
- 流程设计器 `approver.vue` 读取 `formStructure.fields` 时，无法将明细表内部列展开配置「只读 / 编辑 / 隐藏」；
- 移动端 `SubformLayout` 缺乏紧凑卡片式交互。

#### 5. 其他细节与体验缺陷
- **数字组件（`Number`）**：缺少「千分位格式化」「单位后缀（元/天/kg）」「联动金额大写」配置。
- **日期组件（`Date`）**：缺少「默认当前日期」「自动计算两个日期差值（天数/小时数）」。
- **签名组件（`Signature`）**：画板签名直接生成 Base64 存入 `formData` JSON，单据体积膨胀且不利于打印/归档；应自动上传 OSS/文件服务保存 URL。
- **表单设计器外层布局**：`FormDesign.vue` 中 `padding: 12px` 与 `astra-console` 整体风格略显割裂；右侧属性面板「字段大小」「提交按钮颜色」等缺少默认主题对齐。

---

## 三、组件修复与企业级扩展全局设计

### 3.1 存量组件优先修复方案（P0）

| 组件/模块 | 修复方案 |
| :--- | :--- |
| **字典组件（`SelectDict`）** | 1. 后端在 `DictTypeController` 确认/提供 `/system/dict-type/simple-list`（返回 `id, name, type`）；<br/>2. 修改 `dict.ts#dictListParentApi()` 调 `/system/dict-type/simple-list`，返回 `{ label: `${item.name}（${item.type}）`, value: item.type, name: item.name, code: item.type }`；<br/>3. `PropsPanel.vue` 为字典选择框开启 `filterable` 与 `clearable`，并在下方增加「字典项预览」只读标签组；<br/>4. 运行态 `SelectDict` 按 `dictCode` 调用带缓存的 `/system/dict-data/type?type=xxx`（或本地 Pinia DictStore 缓存）替代全量拉取。 |
| **文件上传（`Uploadfile`）** | 1. 统一上传工具函数 `getUploadUrl()` 与 `getUploadHeaders()`（读取 `VITE_BASE_URL + VITE_API_URL + '/infra/file/upload'`，注入 `Authorization` 与 `tenant-id`）；<br/>2. 兼容解析 `{ code: 0, data: url }` 与历史格式；<br/>3. 修复 `limit` 隐藏上传按钮时的 DOM 判空与文件大小/后缀校验提示。 |
| **签名组件（`Signature`）** | 确认签名后将 Canvas Blob 调用统一 `/infra/file/upload` 上传，仅将文件 URL 存入表单值。 |
| **部门/人员组件** | 在 `SelectUser` / `SelectDepart` 属性面板增加「默认当前用户 / 默认当前部门」开关，并在 `ItemDrawer.vue` 发起申请时自动注入默认值。 |

### 3.2 对标泛微（Weaver）的扩展组件规划（P1 - P2）

```mermaid
flowchart LR
    subgraph P1["P1 核心办公扩展组件"]
        C1["公式计算 (Formula)<br/>四则运算 / 日期差 / 明细SUM"]
        C2["金额大写 (MoneyCapital)<br/>自动联动数字字段转大写"]
        C3["流水号 (SerialNo)<br/>按规则自动生成单据编号"]
        C4["当前系统信息 (SystemField)<br/>发起人 / 发起部门 / 申请日期"]
    end

    subgraph P2["P2 集团级协同扩展组件"]
        C5["关联审批单 (RelateProcess)<br/>引用已通过的流程实例"]
        C6["明细表增强 (Subform Pro)<br/>列汇总 / Excel导入 / 列级权限"]
        C7["业务数据选择器 (BizData)<br/>对接外部或系统业务表"]
    end
```

1. **公式计算组件（`Formula`）**
   - **设计态**：在属性面板提供可视化公式编辑器（点击插入当前表单的数字字段、日期字段或明细表列 `SUM(detail.amount)`，支持 `+ - * /` 与 `DAYS(end, start)`）。
   - **运行态**：监听关联字段变化实时计算并写入 `formData`，默认只读展示，值同步进入流程变量 `args`，可直接用于**条件分支路由**（如：`总金额 > 10000` 自动走总经理审批）。
2. **金额大写组件（`MoneyCapital`）**
   - 绑定表单中某个数字/金额字段 ID，自动实时转换为中文大写金额（如 `壹万贰仟叁佰肆拾伍元整`），满足财务报销、付款审批规范。
3. **自动流水号组件（`SerialNo`）**
   - 支持配置前缀 + 日期格式 + 自增位数（如 `FK-{YYYY}{MM}{DD}-{0001}`），发起提交时由后端 Redis/DB 原子发号确保并发唯一。
4. **明细表增强（`Subform Pro`）**
   - **汇总配置**：勾选数值列「开启合计」，表格底部自动渲染汇总行，并将汇总结果绑定为虚拟变量供条件分支判断。
   - **节点列权限**：扩展 `approver.vue` 的 `formConfig` 解析逻辑，支持展开明细表内部子字段，独立控制某节点对明细表「允许增删行 / 仅编辑部分列 / 整表只读」。
5. **关联审批单组件（`RelateProcess`）**
   - 配置允许关联的流程模型范围（如仅限「出差申请」且状态为「已通过」），运行时弹窗勾选单据并以可点击链接卡片展示，点击直接穿透查看关联单据详情。

### 3.3 表单设计器全局体验打磨

1. **设计器画布与面板视觉对齐**：将 `FormDesign.vue` 及 `formEditor` 容器融入 `astra-console` 视觉体系（浅灰画布底色 + 纯白圆角设计区 + 清晰左侧控件分组）。
2. **字段结构同步与条件联动增强**：保存表单时，为 `Subform` 汇总项、公式计算字段同步生成标准 `fields` 描述项，使「流程设计器」中的条件分支、路由分支、触发器入参映射可直接选用这些计算/汇总字段。

---

## 四、分阶段实施路线图

| 阶段 | 聚焦目标 | 核心交付清单 |
| :--- | :--- | :--- |
| **Phase 1（P0 止血修复）** | 消除现有阻塞性 Bug 与反人类体验 | 1. 修复字典组件下拉显示中文名称 + 搜索过滤 + 缓存；<br/>2. 修复 `Uploadfile` 环境变量、鉴权头、返回解析与空指针；<br/>3. 统一设计器画布容器视觉与 `SelectUser/Depart` 默认当前人/部门能力。 |
| **Phase 2（P1 效率与财务刚需）** | 补齐泛微级核心表单组件 | 1. 新增「公式计算」「金额大写」「系统信息（发起人/部门/时间）」「自动流水号」组件；<br/>2. 打通计算字段/汇总值进入流程引擎变量 `args`。 |
| **Phase 3（P2 复杂业务协同）** | 明细表深度能力与跨单据关联 | 1. 明细表支持列汇总、Excel 导入导出、节点列级权限；<br/>2. 新增「关联审批单」与「签名自动转文件 URL」。 |
