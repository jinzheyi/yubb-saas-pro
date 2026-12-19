# shengyu-core 1.1.0 BPM 契约与升级说明

> 日期：2026-12-18　对应总清单：W10 / CORE-01 ~ CORE-08

## 1. 版本与依赖

- `shengyu-core` 全部模块版本：`1.0.1` → `1.1.0`（`shengyu-core-bom` 统一管理）。
- 业务系统 `shengyu-dependencies/pom.xml`：`<shengyu.core.version>1.1.0</shengyu.core.version>`。
- 已移除无用的 `flowlong.version` 属性与历史 `flowLong*` 命名（core 源码内无残留）。

## 2. 核心 SPI 一览

| SPI | 位置 | 作用 | 内核调用点 | 业务默认适配 |
| --- | --- | --- | --- | --- |
| `BpmLifecycleHookSpi` | `core.spi` | 流程发起前 `beforeSubmit` 钩子，可预置流程变量 | `BpmEngineImpl.startProcessInstance` → `BpmContext.applyBeforeSubmit` | `BpmLifecycleHookDispatcher`（业务侧自行驱动，配置 `biz-driven=true`） |
| `BpmNodeHandlerSpi` | `core.spi` | 节点前置/后置处理器 | `BpmContext.createTask`（前置）、`BpmEngineImpl.executeTask/executeRejectTask`（后置 approve/reject） | `BpmNodeHandlerExecutor`（业务侧驱动 revoke/transfer/jump/appendNode 等场景） |
| `TaskTimeoutEscalator` | `core.spi` | 超时升级 / 自动转办 | `BpmEngineScheduler.remind()` 超时分支 | 业务 `BpmTimerTaskJob`（当前无独立 SPI 实现，保留原逻辑） |
| `BpmMatrixLookupSpi` | `core.spi` | 审批矩阵组织/人员解析 | `BpmMatrixRuleEngine` | `BpmMatrixLookupSpiImpl` |
| `BpmOrgSpi` | `core.spi` | 岗位、职级、安全级别、上下级、表单人员字段 | 由业务按需注入调用 | 默认空实现（自动配置提供） |
| `BpmDictProvider` | `core.spi` | 字典数据提供者（解除 `platform_dict_data` 硬编码） | `BpmDataSourceRegistry` 内置 DICT 类型 | `BpmDictProviderImpl` |
| `BpmDataSourceProvider` | `core.spi` | 可扩展数据源类型 | `BpmDataSourceRegistry` | 业务可注册 SQL_QUERY/HTTP_API/SPRING_BEAN 等 |
| `BpmTriggerScanSpi` | `core.spi` | 触发器重试/补偿/超时扫描 | `BpmScheduler.scanTriggers()` | `BpmTimerTaskJob` 实现 |
| `BpmOperatorProvider` | `core.spi` | 当前操作人与租户上下文 | 内核审计/事件 | `SecurityBpmOperatorProvider` |

### 2.1 SPI 驱动开关

```yaml
shengyu:
  bpm:
    spi:
      biz-driven: true   # 业务侧已在监听器中驱动钩子/处理器，内核不重复调用
    scheduler:
      enabled: false     # core 调度器默认关闭；开启后由 core 负责 remind/超时/触发器扫描
```

- 第三方业务系统只需实现 SPI 并保持 `biz-driven: false`（默认），即可由内核自动驱动。
- 业务系统（yubb-saas-pro）已有 `FlowTaskListener`、`BpmProcessTaskServiceImpl` 等按业务语义驱动的逻辑，因此配置 `biz-driven: true`，避免重复执行。

## 3. 钩子 Outbox（CORE-01）

- 契约与运行时位于 `com.shengyu.framework.bpm.core.hook`：
  - `BpmAction` 注解、`BpmTriggerActionHandler` 动作接口（由业务上移）
  - `BpmActionRegistry` 动作注册中心（自动收集容器内所有 `BpmTriggerActionHandler`）
  - `BpmHookLog`（`execStatus`：0 执行中 / 1 成功 / 2 失败待重试 / 3 死信）、`BpmHookLogStore` 存储 SPI、`BpmHookDispatcher` 执行分发 SPI
  - `BpmHookRuntime` / `DefaultBpmHookRuntime`：幂等提交（`idempotentKey`）、指数退避（默认 30s 起，上限 1h）、最大重试 5 次进入死信、执行中超时补偿恢复
- 业务侧默认使用 `InMemoryBpmHookLogStore`，可通过自定义 `BpmHookLogStore` Bean 切换为持久化存储（如 `sy_bpm_trigger_log`）。

## 4. 模型校验与模拟（CORE-05）

- `ProcessModelValidator#validate(ProcessModel)` 返回 `List<BpmValidationIssue>`（`ERROR` 阻断发布 / `WARN` 建议优化）：
  - 结构校验（复用 `ModelHelper.checkNodeModel/checkConditionNode/checkExistApprovalNode`）
  - 可达性（不可达节点 WARN）
  - 条件分支完整性（分支无子节点 ERROR、多个默认分支 ERROR、条件项缺失 WARN）
  - 审批节点人员（固定成员为空由结构校验覆盖，动态解析类型跳过，未配置 setType WARN）
- `ProcessSimulator#simulate(ProcessModel, Map<String,Object> vars)` 输出路径节点、命中分支、条件说明与处理人；不写库、无副作用。
- 业务 `BpmProcessServiceImpl.checkProcessModel` 已委托 `ProcessModelValidator.validateErrors`，保存/发布前执行。

## 5. BpmProcessSetting 契约（流程定义级配置）

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `allowRevocation` | Boolean | 第一个审批节点通过后，提交人仍可撤销申请（仅对配置后发起的流程生效） |
| `allowRevocationNextNode` | Boolean | 下一节点未处理时允许当前审批人撤销 |
| `allowCcAfterEnd` | Boolean | 流程结束后允许参与者手动抄送 |
| `allowRevocationDay` | Boolean | 允许提交人撤销已通过的审批（限定时限内） |
| `allowUpdateDay` | Boolean | 允许提交人修改已通过的审批（仅一次） |
| `allowDelegate` | Boolean | 允许代提交（代提人与实际提交人均需在发起范围内） |
| `allowBatchOperate` | Boolean | 允许审批人批量处理多个任务 |
| `secondOperatePrompt` | Boolean | 浏览不足 3 秒或快捷审批时在审批记录中标记 |
| `repeatOperateSkip` | Integer | 重复审批人策略：1 仅审一次 / 2 连续节点自动同意 / 3 每节点都需审 |
| `lifecycleHooks` | Map | 全局生命周期联动钩子配置（`beforeSubmit` / `onStart` / `onApproveEnd` / `onTerminate`） |

> 以上字段为流程定义级稳定契约；新增字段须在 `BpmProcessSetting` 与前端流程设置页同步，并保持向后兼容（缺省视为关闭）。

## 6. 业务适配改动清单（yubb-saas-pro）

- `shengyu-dependencies/pom.xml`：`shengyu.core.version=1.1.0`
- 删除 `framework/bpm/trigger/BpmAction.java`、`BpmTriggerActionHandler.java`，全部引用改为 `com.shengyu.framework.bpm.core.hook.*`
- 新增 `framework/bpm/BpmDictProviderImpl.java`；`BpmDataSourceServiceImpl.execDict` 改为委托 `BpmDictProvider`
- `BpmProcessServiceImpl.checkProcessModel` 追加 `ProcessModelValidator` 校验
- `BpmTimerTaskJob implements BpmTriggerScanSpi`
- `application.yaml` 增加 `shengyu.bpm.spi.biz-driven=true`、`shengyu.bpm.scheduler.enabled=false`
- W11 已清理业务侧 `flowLongEngine`/`flowLongContext` 历史命名（89 处，含测试反射字段名），统一为 `bpmEngine`/`bpmContext`，行为不变。

---

## 工作日历 SPI 契约（core 1.1.0 补充）

- 接口：`com.shengyu.framework.bpm.core.WorkCalendarService`
  - `boolean isWorkday(LocalDate date)`（必须实现）
  - `default boolean isHoliday(LocalDate date)`
  - `default LocalDateTime calcExpireTime(LocalDateTime startTime, int workDays, LocalTime workTime)`
- 默认实现：`DefaultWorkCalendarService`（周末规则 + 可选法定节假日/调休补班），由 `shengyu.bpm.work-calendar.holidays / extra-workdays` 配置，`@ConditionalOnMissingBean` 注册。
- 业务扩展：业务系统提供 `WorkCalendarService` Bean 即覆盖默认实现；本业务实现为 `BpmWorkCalendarServiceImpl`（读取 `sy_bpm_work_calendar`，租户隔离 + 60s 缓存 + 异常回退周末规则），管理接口 `/bpm/work-calendar/list|save|save-batch|delete`，前端入口「流程模型管理 → 工作日历」（支持多选日期手动批量维护，**不提供导入**，便于每年按国务院节假日通知更新）。


---

## W11 补充契约（core 1.1.0 增强）

### 1. 表达式安全（SEC-07）

- `SpelBpmExpression`：`T()` 类型引用白名单、危险关键字/方法黑名单，禁止 `new`/反射/类加载/系统命令，自定义 `TypeLocator` + `MethodResolver`；`BpmExpression.exprOfArgs` 对字符串值转义单引号。
- 常规条件表达式（`#field == 'x'`、`include` 等）行为不变；危险表达式抛出明确 `IllegalArgumentException`。

### 2. 工作日历与提醒计算

- `WorkCalendarService.calcExpireTime(LocalDateTime startTime, int workDays, LocalTime workTime)` 为统一的工作日到期计算入口；`TaskServiceImpl` 的超期时间（`expireTime`）与提醒时间（`remindTime`，`allowWorkMode` 下 `N:d` 格式）均经 `WorkCalendarService` 顺延，避免节假日误提醒/误超时。
- 业务系统只需提供 `WorkCalendarService` Bean 与手动维护入口即可覆盖默认实现；core 不内置节假日数据导入能力。

### 3. AI 审单 SPI（`com.shengyu.framework.bpm.core.ai`）

| 类型 | 职责 |
| :--- | :--- |
| `BpmAiModelClient` | 业务系统实现的模型调用 SPI：`BpmAiChatResponse chat(BpmAiChatRequest)`；core 不绑定任何厂商 SDK |
| `BpmAiReviewService` / `DefaultBpmAiReviewService` | 提示词组装、结构化 JSON 解析（兼容 Markdown 代码块）、失败或非结构化输出降级、**不抛异常阻断审批** |
| `BpmAiReviewRequest` / `BpmAiReviewResult` / `BpmAiReviewOptions` / `BpmAiReviewHistoryItem` | 审单上下文（表单数据、审批历史、当前节点）、结果（摘要/风险等级/风险点/建议意见/建议动作）、选项与历史项 |
| `ShengyuBpmProperties.Ai` | `shengyu.bpm.ai.*` 开关与模型/超时/最大 token 配置；自动配置 `@ConditionalOnMissingBean(BpmAiModelClient.class)` 注册 `bpmAiReviewService` |

- 业务适配：`BpmAiModelClientImpl` 委托 `system-api` 的 `AiModelApi`；大模型配置独立存放于「系统管理 - AI 模型配置」（`sy_ai_model_config`，OpenAI 兼容 `/chat/completions`，API Key 脱敏、连接测试），**不放在流程引擎菜单内**。
- 审单入口：`POST /bpm/ai/review-summary` + 审批详情页「AI 审单」抽屉，仅辅助展示，不改变审批决策链路。


---

## W12 补充契约（callAi 自动预审与提前放行）

### 1. callAi 自动预审（`DefaultBpmFlowAiHandler`）

- core 新增 `com.shengyu.framework.bpm.core.ai.DefaultBpmFlowAiHandler`（实现既有 `FlowAiHandler` SPI），由 `ShengyuBpmAutoConfiguration.flowAiHandler` 自动注册（`@ConditionalOnMissingBean`，业务可覆盖）。
- 触发：审批节点配置 `callAi`（NodeModel 顶层字段，任意非空值启用）后，`SimpleCreateTaskHandler` 创建待办时自动调用。
- 决策语义：
  - 置信度 ≥ `extendConfig.aiConfig.confidenceThreshold`（默认 0.8）且建议 AGREE → `autoCompleteTask` 自动通过；
  - 同条件且建议 REJECT → `autoRejectTask` 自动拒绝；
  - 其余（低置信度 / 建议 REVIEW / 调用失败 / 降级）→ **转人工**：任务保留，`aiDecision` 统一记为 `REVIEW`，原始建议写入 `aiAdvice`（不阻断人工审批链路）。
- 流程变量约定：`aiDecision` / `aiAdvice` / `aiRiskLevel` / `aiSummary`（详情页 AI 横幅与后续条件分支可引用）。
- `decideRoute` / `decideInclusiveRoutes`：AI 决策条件分支/包容分支目标 NodeKey（返回 null 走规则表达式兜底）。

### 2. 定时/延迟节点提前放行

- 语义与调度器到期执行同链路（`BpmEngine.autoCompleteTask`），业务侧入口 `POST /bpm/process-task/timer/early-release/{taskId}`，权限=发起人或管理员，仅 `TaskType.timer` 任务可用。

### 3. 多挂载子表单契约（业务侧 `extendConfig`）

- `subFormConfigs: [{templateId, templateName, requiredOnAgree, writeBackMappings, fieldPermissions}]`（≤3）；兼容 `subFormConfig` 单挂载。
- 快照：`nodeSubFormData = {subForms:[{templateId, templateName, formStructure, formData}...]}`（兼容旧 `{templateId, formData}`）；各子表单数据域隔离，`formData` 不合并。
- 回写 `targetVarKey` 跨子表单唯一：配置期（设计器保存 + `checkProcessModel`）阻断，运行期 first-wins + warn。
- `fieldPermissions`：`[{id, label, opera(0 只读/1 编辑/2 隐藏), required}]`，详情页按子表单独立应用。
