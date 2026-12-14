# BPM「延迟等待」与「路由分支」全链路调研及全局设计实施文档

> **文档定位**：针对工作流设计器中的「延迟等待（`delayProcess` / `TaskType.timer(6)`）」与「路由分支（`routeBranch` / `TaskType.routeBranch(23)`）」两个核心控制节点，开展前后端全链路闭环核查，对标 **泛微（Weaver e-cology）与主流低代码审批平台（飞书/钉钉）** 的设计规范，给出缺陷清单与可直接落地的全局设计与实施规划。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 共用 `BpmTimerTaskJob` 定时调度器的延迟触发器设计：[trigger-global-design.md](./trigger-global-design.md)

---

## 第一部分：延迟等待（延时处理 `TaskType.timer`）

### 1.1 现有设计能否闭环？

**结论：当前完全无法闭环，流程运行到「延迟等待」节点后会永久挂起（死等）。**

```mermaid
flowchart LR
    A["1. 设计态: delayProcess.vue<br/>配置固定时长(天/时/分)或时间点<br/>写入 extendConfig.time"] --> B["2. 引擎入库: TaskServiceImpl (L1587)<br/>调用 loadExpireTime 计算 expireTime<br/>创建 PerformType.timer 的 BpmTask"]
    B -. "3. 调度断链 (缺失)" .-> C["缺少定时扫描 Job / 延迟队列<br/>无任何代码扫描 expire_time <= NOW()<br/>并推进到下一节点"]
```

### 1.2 前后端全链路缺陷清单

| 维度 | 文件位置 | 缺陷描述 | 严重度 |
| :--- | :--- | :--- | :--- |
| **后端无到期调度器** | `shengyu-module-bpm` 全局 | `TaskServiceImpl.java`（L1587-1588）仅保存了一条 `perform_type = timer` 且带 `expire_time` 的 `BpmTask`，**整个业务模块与引擎层没有任何 Quartz Job / `@Scheduled` / 延迟队列去扫描到期任务并调用 `flowLongEngine.autoCompleteTask(...)` 推进流程**，导致流程永远卡死。 | **P0 致命** |
| **任务类型判断逻辑 Bug** | `BpmProcessTaskServiceImpl.java` (L748) | `if (!(PerformType.timer.eq(performType) && PerformType.trigger.eq(performType)))` 使用了 `&&`（同一字段不可能同时等于两个枚举），导致条件恒为 `true`，定时器任务在待办/流转逻辑中未被正确过滤隔离。 | **P1 严重** |
| **前端初始化空指针与变量误用** | `delayProcess.vue` (L130, L136) | 1）`this.nodeConfig.extendConfig.time.split(':')` 未做空值保护，新建节点无 `time` 时直接报 JS 异常；<br/>2）L136 误写成 `if (this.form.delayType === '2')`（`mounted` 阶段 `this.form` 为 `{}`），导致时间点模式回显失效。 | **P1 严重** |
| **时间点语义模糊** | `delayProcess.vue` (L63-66) | `delayType === '2'` 仅选 `HH:mm:ss`（如 `09:00:00`），未明确“当天该时间点（若已过则顺延次日）”还是“指定日期时间”，且缺少「按表单日期字段到期」「跳过节假日/仅工作日计时」等常用业务场景。 | **P2 体验** |
| **运行态缺少人工提前放行与倒计时展示** | `approvalDetailItem.vue` | 流程卡在延迟节点时，管理员/发起人在流程图与详情页看不到“预计放行时间（`expireTime`）”，也缺少流程监控下的「立即放行/跳过等待」运维操作。 | **P2 体验** |

### 1.3 大厂（泛微 / 钉钉 / 飞书）如何设计「延迟等待」？

1. **三类标准等待模式**：
   - **固定时长等待**：支持 `天 / 小时 / 分钟`，可选「自然日」或「仅工作日（对接企业日历）」。
   - **等待至指定时间点**：支持「固定日期时间（`yyyy-MM-dd HH:mm`）」或「次日/本周/本月指定时刻」。
   - **动态表单字段驱动**：选择主表单中的日期/时间控件（如“合同生效日”“入职日期”），支持偏移量（如：`入职日期 前 1 天 09:00`）。
2. **分布式高可靠调度机制**：
   - 底层任务表记录 `expire_time` 并建立索引，通过 **分布式调度器（如 Quartz / XXL-Job + 分布式锁）每 10~30 秒扫描一次到期任务**（或在入库时同时投递延迟消息 + DB 兜底扫表），唤醒时务必带上 `TenantContextHolder` 多租户上下文。
3. **可观测与可干预**：
   - 待办/监控卡片清晰显示「等待至 `2026-12-12 09:00:00` 自动流转」；
   - 流程管理员可在「流程监控」中手动点击「立即结束等待并推进」。

### 1.4 落地设计与实施清单

1. **后端调度闭环（P0）**：
   - 在 `shengyu-module-bpm-biz` 新增定时任务 `BpmTimerTaskJob`（或集成现有 `shengyu-spring-boot-starter-job` Quartz Job），扫描 `sy_bpm_task` 中 `perform_type IN (timer, trigger)` 且 `expire_time <= NOW()` 的记录：
     - 按租户分组通过 `TenantUtils.execute(tenantId, ...)` 恢复租户上下文；
     - 对 `PerformType.timer` 任务：调用 `flowLongEngine.executeTask(taskId, systemCreator, null, TaskState.autoComplete, TaskEventType.autoComplete)` 自动归档并推进下一节点；
     - 加分布式锁（`Redisson` 锁 key：`bpm:timer:task:{taskId}`）防止多实例重复推进。
   - 修复 `BpmProcessTaskServiceImpl.java` L748 逻辑为 `if (!PerformType.timer.eq(performType) && !PerformType.trigger.eq(performType))`。
   - 在流程监控接口增加「手动放行延迟节点」能力。
2. **前端配置与交互升级（P1）**：
   - 修复 `delayProcess.vue` 的空值保护与 `mounted` 回显 Bug；
   - 扩展 `delayType` 支持：1）固定时长；2）指定时刻（明确今日/次日语义）；3）表单日期字段 + 提前/延后偏移；
   - 在节点卡片摘要 `toText` 与流程详情状态栏展示清晰的预计唤醒时间。

---

## 第二部分：路由分支（`routeBranch` / `TaskType.routeBranch(23)`）

### 2.1 现有设计能否闭环？

**结论：核心引擎能够按条件跳转，但当前设计存在「死循环风险、无默认分支语义、并行网关破坏风险、条件表达能力弱」四大隐患，难以直接用于复杂生产配置。**

```mermaid
flowchart TD
    R1["流程执行到 routeBranch 节点<br/>NodeModel.execute (L399)"] --> R2["flowConditionHandler.getRouteNode<br/>按 routeNodes 顺序匹配第一个满足条件的分支"]
    R2 -- "命中某分支" --> R3["executeJumpTask(..., routeNode.nodeKey, TaskType.routeJump)<br/>直接跳转到目标 nodeKey"]
    R2 -- "全部不命中" --> R4["静默执行 this.getChildNode()<br/>继续向下流转 (缺少显式默认分支说明)"]
```

### 2.2 前后端全链路缺陷清单

| 维度 | 文件位置 | 缺陷描述 | 严重度 |
| :--- | :--- | :--- | :--- |
| **存在无限死循环跳转风险** | `routeBranch.vue` (L71)<br/>`NodeModel.java` (L407) | `validNodeList` 允许选择上游节点（甚至路由节点自身），若目标节点执行后再次流回该路由节点且条件未变，引擎会无限循环跳转直到栈溢出或死循环；引擎侧也未限制单实例路由跳转最大次数。 | **P0 致命** |
| **可跳转到并行/包容分支内部节点** | `routeBranch.vue` (`validNodeList`) | 若路由直接跳入某个并行分支（`parallel`）内部，会导致该并行分支的兄弟分支未创建、后续汇聚节点异常或流程无法正常结束。 | **P1 严重** |
| **无「默认分支」显式提示与优先级排序** | `routeBranch.vue` | 当所有 `routeNodes` 条件都不满足时，引擎会走 `this.getChildNode()`，但抽屉 UI 上完全没有说明“未命中任何条件时将走后续默认连线”，且多个路由分支之间不支持拖拽/上下调整匹配优先级。 | **P1 严重** |
| **跳转历史语义与回退干扰** | `TaskServiceImpl.java` (L224, L233) | 路由跳转与普通人工跳转共用 `TaskType.routeJump`，审批记录中缺乏“因命中路由分支【xxx】自动跳转至【yyy】”的可读日志；且当后续节点发生「驳回上一节点」时，需明确是回到跳入前的节点还是静态模型父节点。 | **P2 体验** |
| **条件字段运算符单一** | `routeBranch.vue` (L121-134) | 所有条件值均为纯文本 `<el-input>`，无法针对发起人部门/角色、数字区间、日期、多选包含（`in / contains`）做结构化配置。 | **P2 体验** |

### 2.3 大厂（泛微）如何设计「路由分支 / 出口条件」？

1. **模型级拓扑约束（禁止跨网关非法跳转）**：
   - 泛微的出口条件与跳转严格区分「同层级顺序出口」与「跨节点任意跳转」：
     - **目标节点安全过滤**：下拉列表自动过滤掉「当前路由节点自身」以及「处于并行/包容分支内部的子节点」；若允许向**上游节点**回跳（循环重试场景），必须显式标记为「允许回环」并配置最大循环次数上限（如默认最多 10 次，超限报错终止）。
2. **优先级可视化 + 显式兜底分支**：
   - 路由规则列表支持上移/下移调整匹配优先级（标注 `优先级 1 / 2 / ...`）；
   - 抽屉底部明确展示「兜底规则：以上条件均不满足时，继续流转至下一节点（默认连线）」。
3. **结构化条件构造器**：
   - 根据所选表单控件类型（数字/金额、日期、单选/多选、人员/部门/角色）动态切换运算符与值输入控件（数字框、日期选择器、组织架构选择器），与「条件分支（`branch.vue`）」复用同一套条件表达式组件。

### 2.4 落地设计与实施清单

1. **引擎安全防线（P0）**：
   - 在 `NodeModel.execute`（`routeBranch`）执行 `executeJumpTask` 前，在 `execution.getArgs()` 维护 `_routeJumpCount:{nodeKey}` 计数器，若单实例同一路由节点跳转超过阈值（如 `20` 次）抛出明确业务异常，彻底杜绝死循环。
   - 在流转历史（`BpmHisTask`）中记录路由命中名称与跳转目标，方便审计排查。
2. **前端配置升级（P1）**：
   - 过滤 `routeBranch.vue` 中的 `validNodeList`，排除自身及并行/包容分支内部非顶层节点；若选择上游节点，给出橙色预警提示「选择上游节点可能形成循环」。
   - 增加分支优先级上移/下移按钮与底部「默认兜底路径」提示卡片。
   - 抽取公共 `<ConditionEditor />` 组件，统一服务于 `branch.vue`（条件分支）与 `routeBranch.vue`（路由分支）。
