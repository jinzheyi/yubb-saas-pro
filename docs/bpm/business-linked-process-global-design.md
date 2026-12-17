# 企业级复杂流程扩展架构设计：动态数据源、JS 脚本增强、前后置处理器与自定义代码引擎

> **架构定位**：本文立足 `shengyu-core` + `yubb-saas-pro` 现有底座，深度对标 **泛微 e-cology / e-builder、金蝶云苍穹、用友 BIP、钉钉宜搭 Pro**，全面规划支撑任意企业级复杂业务联动（请假销假、预算占扣、合同用印、采购 ERP 同步、第三方电子签章回调等）的**全栈可扩展架构**。

---

## 一、总体扩展架构图（四位一体企业级能力底座）

```mermaid
flowchart TB
    subgraph UI["设计态（FormEditor + scWorkflow + ExtendSet）"]
        DS["1. 动态数据源中心<br/>DataSource Hub (API / Bean / SQL / Dict)"]
        JS["2. 表单双轨逻辑引擎<br/>可视化逻辑(显隐/必填/只读/校验/赋值) + JS增强沙箱"]
        NH["3. 节点处理器与全局钩子<br/>前置/后置处理器 + 生命周期钩子 + 包容分支/服务节点"]
        CD["4. 自定义代码设计器<br/>前端JS脚本编辑器 + 后端Bean注册/Groovy沙箱 + 在线试跑"]
    end

    subgraph RT["运行态（ItemDrawer + FlowLong + BpmTrigger + SyBpmTriggerLog）"]
        F_RT["表单运行态引擎<br/>onLoad -> onChange -> beforeSubmit"]
        P_RT["流程运行态引擎<br/>BeforeSubmit -> PreHandler -> 审批/服务节点 -> PostHandler -> OnEnd/OnTerminate"]
        AUDIT["统一审计与补偿台账<br/>sy_bpm_trigger_log + Redisson分布式锁 + 重试Job"]
    end

    UI --> RT
```

---

## 二、动态数据源中心（DataSource Hub）整体设计

### 2.1 痛点与设计原则
大厂**绝不允许**在表单 JSON 或每个流程节点里直接散落硬编码 HTTP URL 与密码。应由租户管理员在「工作流中心 -> 数据源管理」统一注册，表单与流程节点仅按 **`dsCode` + 参数映射** 消费。

### 2.2 数据模型：`sy_bpm_datasource`
| 字段 | 说明 |
| :--- | :--- |
| `ds_code` | 唯一编码（如 `hr_leave_balance`、`erp_budget_check`） |
| `ds_type` | `SPRING_BEAN`（内部服务方法）、`HTTP_API`（外部 REST 接口）、`SQL_QUERY`（只读参数化 SQL）、`DICT`（字典） |
| `config_json` | 连接配置：URL/Method/Headers/鉴权凭据引用、或 Spring Bean + Method、或受控只读 SQL |
| `param_schema` | 入参定义（如 `userId`, `leaveType`），支持表达式注入 `${form.xxx}` / `${user.id}` / `${tenant.id}` / `${instance.id}` |
| `result_schema` | 出参结构定义，供表单与节点可视化做字段映射 |

### 2.3 表单与节点消费机制
- **触发时机**：
  - `onLoad`（表单打开时自动加载，如带出当前人部门、可用余额）；
  - `onFieldChange`（监听指定字段变更自动触发，内置 300ms 防抖与并发请求取消）；
  - `manual`（按钮或 JS 脚本主动调用）。
- **多目标映射**：支持将一次接口返回同时映射到**多个表单字段**（如 `availableDays -> balanceDays`）、**下拉/级联动态选项**、或**明细表多行数据批量回填**。

---

## 三、表单「可视化逻辑 + 必要 JS 函数」双轨联动设计

结合源码盘点（`LogicComponent.vue` + `use-logic/index.js` + `generateFilterdata.js`）：

### 3.1 第一轨：低代码可视化逻辑控制（覆盖 90% 常规场景）
1. **补齐 [generateFilterdata.js](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/components/Panels/Config/components/generateFilterdata.js) 全组件条件支持**：
   - 为 `selectDict`、`selectUser`、`selectRole`、`selectDepart`、`formula`、`moneyCapital`、`serialNo`、`systemField`、`relateProcess` 补全 `renderType` 与 `operatorKey`，消除现有扩展组件无法参与条件判断的盲区。
2. **激活并扩展 [LogicComponent.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/components/Panels/Config/components/LogicComponent.vue)**：
   - 保留已有的 `visible`（显隐）、`required`（必填）、`readOnly`（只读）；
   - **启用已注释的 `validation`（跨字段校验断言）**：支持 `applyDays <= balanceDays`、`endTime > startTime` 等条件阻断与自定义报错；
   - **新增 `setValue`（动态赋值/清空）** 与 **`dataSource`（触发数据源查询回填）**。
3. **日期区间与时长计算增强**：放开 [PropsPanel.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/components/flowComponents/packages/formEditor/components/Panels/Config/components/PropsPanel.vue#L52-L67) 的 `datetimerange`，支持按工作日历/自然日自动计算时长。

### 3.2 第二轨：必要 JS 函数与受控脚本沙箱（覆盖 10% 复杂场景）
对标宜搭「JS 动作面板」与泛微 `WfForm` API，在 `formEditor` 全局配置新增 **「JS 增强设计器」**：
- **标准生命周期钩子**：
  - `onFormLoad(ctx)`：表单渲染完成初始化；
  - `onFieldChange(fieldKey, newVal, oldVal, ctx)`：字段变更联动（支持复杂计算、异步查数、动态修改明细表行）；
  - `beforeSubmit(ctx)`：提交前自定义异步校验，返回 `false` 或 `Promise.reject('原因')` 直接阻断提交。
- **内置安全沙箱 API（`ctx` 对象）**：
  - `ctx.getValue(key)` / `ctx.setValue(key, val)` / `ctx.setSubformRow(subKey, rowIdx, patch)`
  - `ctx.setFieldState(key, { visible, required, readOnly, disabled, options })`
  - `ctx.callDataSource(dsCode, params)`（通过后端代理安全调用数据源，不暴露外部密钥）
  - `ctx.user`（当前用户/部门/角色）、`ctx.message`、`ctx.dayjs`
- **安全隔离**：运行态通过 `new Function('ctx', ...)` + 受限代理执行，禁止直接访问 `localStorage`、`cookie`、`eval` 与任意全局 DOM。

---

## 四、流程节点企业级设计：前后置处理器、自定义代码与高级节点

### 4.1 节点「前置处理器（Pre-Handler）」与「后置处理器（Post-Handler）」
对标泛微「节点前/后附加操作」，在 `NodeModel.extendConfig` 中为每个业务节点（`promoter`、`approver`、`subProcess`）增加标准扩展槽位：

| 处理器类型 | 执行时机 | 典型企业级用途 | 执行保障 |
| :--- | :--- | :--- | :--- |
| **前置处理器 (`preHandlers[]`)** | 任务节点激活/创建待办前 | 1. 动态计算或覆盖审批人（如调用规则引擎定人）；<br/>2. 初始化节点附加子表单默认值；<br/>3. 满足业务豁免条件时自动跳过节点。 | 同步执行；支持多处理器按 `order` 串行执行。 |
| **后置处理器 (`postHandlers[]`)** | 审批人提交（同意/驳回/转交）时 | 1. **同步事务模式**：与审批提交同事务（或强一致接口），失败直接回滚并提示用户（如 ERP 核销失败不允许审批通过）；<br/>2. **异步补偿模式**：写入 `sy_bpm_trigger_log`，失败由后台重试 Job 补偿。 | 可配置触发动作过滤（仅同意时 / 仅驳回时 / 任意操作），支持参数映射与返回值回写流程变量。 |
| **全局生命周期钩子 (`lifecycleHooks`)** | 挂载在 `ExtendSet.vue` | `BeforeSubmit`（提交前校验）、`OnStart`（发起预占）、`OnApproveEnd`（通过结算）、`OnTerminate`（驳回/撤销/超时统一释放）。 | 彻底解决画布局部 `trigger` 在中途被驳回/撤销时走不到的问题。 |

### 4.2 后端「自定义代码设计器」与插件化 SPI 体系
大厂针对后端复杂逻辑提供 **「安全脚本 + 强类型 SPI 动作市场」** 双轨方案：
1. **SPI 动作注册中心（推荐用于核心业务）**：
   - 基于现有 `BpmTriggerActionHandler` 升级注解驱动 `@BpmAction(code = "...", name = "...", category = "...")`，业务模块（HR、财务、CRM）编写标准 Spring Bean 后自动注册到流程设计器下拉列表，并声明入参/出参 Schema。
2. **在线脚本引擎与代码设计器（用于敏捷定制）**：
   - 集成 **AviatorScript** 或 **受控 Groovy Sandbox**（白名单拦截 `System.exit`、`Runtime.exec`、`java.io.File` 等危险类），在流程设计器内提供带语法高亮的「自定义脚本编辑弹窗」+ **「模拟入参在线试跑（Test Run）」** 面板，可直接操作 `flowVars`、`formData`、`springBeanProxy` 并返回计算结果或校验结论。

### 4.3 补齐大厂全节点矩阵（基于 `shengyu-core` `TaskType`）
- **包容分支（`TaskType.inclusiveBranch = 9`）**：后端 `NodeModel.inclusiveNodes` 已定义，开放前端画布节点，支持「多条件同时成立时并行派发多条分支并最终汇合」。
- **服务任务节点（升级 `trigger` 为同步/异步 Service Task）**：增加「同步等待响应 + 出参回写流程变量 + 失败阻断策略」。
- **外部消息等待节点（Callback / Event Wait）**：流程流转到此节点后自动挂起，生成唯一 `correlationKey`，等待外部系统（如电子签章平台签署完成回调、支付成功 MQ）回调 `/bpm/callback/resume` 后自动恢复推进。
- **审批超时高级策略 & 销假冲销**：结合 `NodeModel.allowWorkMode`（工作日历 SLA）实现超时自动催办/自动升级主管/自动转办；激活 [ExtendSet.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/create/components/ExtendSet.vue#L12-L25) 已预留的「已通过单据允许销假/红冲变更」能力。

---

## 六、精确开发契约与全链路闭环检查表（防断档必读）

### 6.1 数据库与后端契约
1. **`sy_bpm_datasource` 建表要点**：`id`、`tenant_id`、`ds_code`（唯一索引 `uk_tenant_ds_code`）、`ds_name`、`ds_type`（`SPRING_BEAN`/`HTTP_API`/`SQL_QUERY`/`DICT`）、`config_json`、`param_schema`、`result_schema`、`status`（0启用/1停用）及标准 BaseDO 字段。
2. **后端管理接口（`BpmDataSourceController`）**：
   - `/bpm/datasource/page`、`create`、`update`、`delete`、`simple-list`（供表单与流程设计器下拉选择）
   - `POST /bpm/datasource/execute`（运行态统一代理执行入口：校验租户权限 -> 解析参数模板 -> 调用 Bean/HTTP/只读SQL -> 返回 `{ code: 0, data: ... }`）
   - `POST /bpm/datasource/test`（设计态在线试跑）
3. **`NodeModel.extendConfig` 新增键名（与 `README.md` 保持一致）**：
   - `preHandlers`: `Array<{ order, handlerType: 'spring_bean'|'http_webhook'|'script', actionCode, dsCode?, paramMapping, onError: 'block'|'ignore' }>`
   - `postHandlers`: `Array<{ order, onAction: 'approve'|'reject'|'transfer'|'all', syncMode: 'sync'|'async', handlerType, actionCode, paramMapping, outputMapping, onError }>`
   - 流程全局 `processSetting.lifecycleHooks`（存于流程模型扩展配置中）：`{ beforeSubmit: [...], onStart: [...], onApproveEnd: [...], onTerminate: [...] }`。

### 6.2 前端表单 JSON Schema 契约（`formEditor`）
```json
{
  "logic": { "visible": [], "required": [], "readOnly": [], "validation": [], "setValue": [] },
  "dataSources": [
    {
      "id": "ds_rule_1",
      "dsCode": "hr_leave_balance",
      "trigger": "onFieldChange",
      "watchFields": ["leaveType"],
      "paramMapping": { "leaveType": "${form.leaveType}", "userId": "${user.id}" },
      "resultMapping": { "availableDays": "balanceDays" }
    }
  ],
  "jsEnhance": {
    "enabled": false,
    "onFormLoad": "",
    "onFieldChange": "",
    "beforeSubmit": ""
  }
}
```

### 6.3 全链路闭环检查清单（开发完成后逐项验收）
- [ ] **设计态 -> 落库**：`formEditor` 保存 `validation` / `dataSources` / `jsEnhance` 后重新编辑不丢失；`generateFilterdata.js` 支持全部自定义组件（含 `selectDict`/`formula`/`selectUser`）。
- [ ] **发起态联动**：打开 `ItemDrawer` 时 `onLoad` 与 `onFieldChange` 能通过 `/bpm/datasource/execute` 正确回填只读字段；`validation` 与 `beforeSubmit` 失败时阻断提交并弹出明确提示。
- [ ] **全局生命周期闭环**：发起前 `BeforeSubmit` 失败不创建 `BpmInstance`；发起后 `OnStart`、通过后 `OnApproveEnd`、中途驳回/撤销后 `OnTerminate` 均触发并写入 `sy_bpm_trigger_log`。
- [ ] **前后置处理器闭环**：同步 `postHandler` 抛异常时当前审批事务回滚、任务保持待办状态；异步 `postHandler` 失败进入 `sy_bpm_trigger_log` 支持重试。


| 阶段 | 核心交付物 | 业务价值 |
| :--- | :--- | :--- |
| **Phase 1（数据与逻辑贯通）** | 1. `sy_bpm_datasource` 数据源中心与表单联动查询；<br/>2. 补齐 `generateFilterdata.js` 全组件 + 放开 `validation` 校验 + `setValue` 赋值；<br/>3. `ExtendSet.vue` 全局生命周期钩子（`BeforeSubmit` / `OnStart` / `OnApproveEnd` / `OnTerminate`）。 | 跑通请假查余额、预算占扣、异常自动释放等 80% 业务联动场景。 |
| **Phase 2（脚本与前后置处理器）** | 1. 表单 `JS 增强设计器`（`onFormLoad` / `onFieldChange` / `beforeSubmit` 安全沙箱）；<br/>2. 节点 `preHandlers` / `postHandlers`（同步/异步模式）；<br/>3. `trigger` 同步服务调用与变量回写 + `spring_bean` SPI 扫描注册。 | 支持金融/ERP 级强事务校验与深度定制脚本，对标泛微核心扩展度。 |
| **Phase 3（高阶企业节点与在线调试）** | 1. 前端开放 `inclusiveBranch` 包容分支 + `Callback` 外部等待节点；<br/>2. 后端 Groovy/Aviator 沙箱脚本设计器与在线试跑台；<br/>3. 字段级脱敏权限与已通过审批单据销假/红冲闭环。 | 达到集团级低代码流程平台完整形态。 |
