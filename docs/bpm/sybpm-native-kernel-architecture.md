# SyBpm 圣钰企业级自主流程引擎内核架构设计

> **分支**：`feat/sybpm-native-kernel`  
> **目标**：在圣钰科技 100% 自主知识产权体系下，构建高健壮性、集群安全、易维护的企业级 BPM 执行内核 `SyBpm`，直接承接现有 `sy_bpm_*` 数据表、Vue3 设计器与 Flutter 移动端。

---

## 一、核心设计原则

1. **零妥协可靠性**：用 **显式状态机 + Execution Token + 不可变模型快照 + 乐观锁/分布式锁 + 事务性 Outbox** 取代脆弱的 `parentNode` 指针递归和进程内本地锁。
2. **100% 自主 IP 边界**：新内核位于 `com.shengyu.framework.bpm.kernel.*`，零外部工作流引擎依赖或命名影子。
3. **无损承接业务资产**：继续复用现有 Vue3 表单/流程设计器、审批矩阵、工作日历、AI 预审、套打模板、OpenAPI 与 Flutter 移动端。
4. **黄金回归测试门禁**：每一阶段交付必须伴随全场景单元测试与并发压力测试，全部绿灯才允许推进下一阶段。

---

## 二、分层架构总览

```mermaid
flowchart TB
    UI["接入层：Vue3 管理端 / Flutter APP / OpenAPI 网关"] --> BIZ["业务编排层：shengyu-module-bpm-biz<br/>(审批矩阵 / 工作历 / 子表单 / AI / 权限 / 触发器)"]
    BIZ --> API["SyBpm 内核门面：com.shengyu.framework.bpm.kernel"]
    API --> SM["SyBpmStateMachine<br/>显式状态机守卫"]
    API --> MODEL["SyBpmImmutableModel<br/>不可变编译模型快照"]
    API --> TOKEN["SyBpmTokenCoordinator<br/>DAG 执行令牌 Fork/Join"]
    API --> OUTBOX["SyBpmOutboxPublisher<br/>事务性事件 Outbox"]
    TOKEN --> DB["持久化层：sy_bpm_* + Redis 分布式锁"]
    OUTBOX --> DB
```

---

## 三、四大核心原语设计

### 1. 显式状态机（`SyBpmStateMachine`）
集中管理 **流程实例（Instance）** 与 **任务（Task）** 的合法状态转移矩阵，任何绕过状态机的写入都会抛出 `SyBpmEngineException(INVALID_STATE_TRANSITION)`：

- **实例状态**：`DRAFT(-1)` / `ACTIVE(0)` / `SUSPENDED(1)` / `COMPLETED(2)` / `REJECTED(3)` / `REVOKED(4)` / `TERMINATED(5)` / `DESTROYED(6)` / `TIMEOUT(7)`
- **终态冻结原则**：`COMPLETED` / `REJECTED` / `REVOKED` / `TERMINATED` / `DESTROYED` / `TIMEOUT` 一律不可再转出，彻底杜绝挂起/恢复误改终态单据。
- **挂起态原则**：`SUSPENDED` 下仅允许 `RESUME -> ACTIVE` 或管理强制终止，禁止普通任务推进与子流程重启主流程。

### 2. DAG 执行令牌（`SyBpmExecutionToken` + `SyBpmTokenCoordinator`）
每个活动执行分支持有独立 Token，而非依赖单一的 `instance.currentNodeKey`：

- `ROOT`：主流程根令牌
- `PARALLEL`：并行网关 Fork 产生的分支令牌（所有兄弟令牌到达 Join 后才推进汇聚节点）
- `INCLUSIVE`：包容网关 Fork 产生的分支令牌（所有**被激活的**分支令牌完成后推进汇聚节点）
- `SUBPROCESS`：主流程调用子流程（含多实例）产生的子作用域令牌，精准绑定 `callNodeKey` 与 `childInstanceId`，从根源上消除并行分支覆盖 `currentNodeKey` 导致的误重启问题。
- **幂等防重汇合**：Token 完成使用 CAS/原子状态校验，同一分支重复回调不会触发两次 Join 推进。

### 3. 不可变编译模型快照（`SyBpmImmutableModel`）
流程定义 JSON 解析后一次性编译为只读索引结构：
- `nodeByKey`：`O(1)` 节点查询（覆盖 `conditionNodes`、`parallelNodes`、`inclusiveNodes`、`routeNodes`、`childNode`）
- `parentByKey`：只读父子拓扑映射（无可变 `parentNode` 指针，无循环引用序列化风险）
- `callProcessNodes`：预索引全部子流程调用节点
- 所有对外返回的集合均为不可变副本，彻底杜绝 `customRejectStart` 等操作原地污染本地缓存。

### 4. 事务性 Outbox（`SyBpmOutboxEvent` + `SyBpmOutboxPublisher`）
内核状态变更与事件（待办通知、触发器、Webhook、生命周期钩子、审计日志）在同一事务内形成标准不可变事件信封 `SyBpmOutboxEvent`（含 `eventId`、`tenantId`、`instanceId`、`taskId`、`eventType`、`idempotentKey`、`payload`、`occurredAt`），由调度器可靠异步投递与退避重试。

---

## 四、演进路线与验收门禁

| 阶段 | 交付内容 | 验收门禁 |
| :--- | :--- | :--- |
| **Stage 1（当前）** | `SyBpm` 内核核心原语：`SyBpmEngineException`、`SyBpmStateMachine`、`SyBpmExecutionToken`、`SyBpmTokenCoordinator`、`SyBpmImmutableModel`、`SyBpmOutboxEvent` + 黄金基础测试集 | `mvn test` 全绿（含状态机穷举与并发 Fork/Join 压测） |
| **Stage 2** | 节点执行器与调度器：单人/顺序/会签/或签/票签（精确权重占比）、条件/并行/包容/路由（防环熔断）、子流程（同步/异步/多实例/`onParentRevoke`） | 全场景黄金回归测试全绿 |
| **Stage 3** | 接入层全面切换 `shengyu-module-bpm-biz` 至 `SyBpm` 新内核，统一表映射与分布式锁 | `shengyu-module-bpm-biz` 全量单测 + 冒烟全绿 |
| **Stage 4** | 下线旧 `core.impl` 实现，完成全链路（Web + Flutter + OpenAPI）端到端验收 | 零旧内核残留、零回归缺陷 |
