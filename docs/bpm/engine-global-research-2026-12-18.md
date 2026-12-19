# 圣钰 BPM 流程引擎全局调研报告（面向开源与 shengyu-core 能力沉淀）

> 调研日期：2026-12-18  
> 调研范围：`yubb-saas-pro`（`shengyu-module-bpm` + `shengyu-ui-admin-vue3` 流程设计器/流程中心）与 `shengyu-core`（`shengyu-spring-boot-starter-bpm` 1.0.1）  
> 调研目标：① 判断业务系统还有哪些通用能力可下沉 `shengyu-core`；② 摸清多维审批矩阵规则中心、节点前后置处理器、扩展设置生命周期钩子等能力的真实实现与缺陷；③ 对标泛微（e-cology E9/E10、e-Builder）的流程引擎能力模型，给出"运维易用 + 专业企业级"的改造路线。

---

## 0. 结论摘要（TL;DR）

1. **分层已经成形，但"内核"还不够内核。** 引擎底座已抽到 `shengyu-core`（`shengyu-spring-boot-starter-bpm`，192 个 Java 文件 / 20,321 LOC），业务侧 `shengyu-module-bpm-biz` 仍有 165 个 Java 文件 / 14,941 LOC。近期 core 提交 `b6b1fce` 已把"多维矩阵规则引擎、规则条件评估、内置动作执行器、3 个 SPI"下沉，但**真正值钱的通用能力——钩子/触发器运行时、条件分流、审计与重试、数据源注册中心、定时调度——仍全部写在业务模块**，且引擎内核并未驱动这些 SPI（SPI 只被业务侧自己调用）。这是下一步最大的一块可抽取空间。

2. **当前最严重的不是"功能少"，而是"语义失真 + 安全裸奔 + 可靠性缺口"**，在开源前必须先止血：
   - **P0 越权**：`shengyu-module-bpm` 全部 12 个 Controller 共约 127 个端口中，`@PreAuthorize` 数量为 **0**（对比 `shengyu-module-system` 有 78 处）。任意已登录用户可调用矩阵保存、数据源新增、触发器试算、监控终止/改模型等管理接口。
   - **P0 审批可被"重试"自动推进**：前置处理器失败进入"待重试"后，`FlowTaskTrigger.retryTriggerLog()` 会把仍处于待办的任务当作"触发器挂起任务"直接 `executeTask` 自动通过（`FlowTaskTrigger.java:340-347` + `BpmNodeHandlerExecutor.java:53-56`）。
   - **P0 任意代码/SQL/URL 执行面**：动态数据源支持任意 `SELECT`（无表白名单、无租户约束）、`spring_bean` 通过 `beanName+methodName` 反射调用任意 Bean、`http_webhook` 无域名白名单，且 `/bpm/trigger/test-hook` 支持 `realExecute=true` 真实调用，均无权限校验。
   - **P1 "异步补偿"是假的**：`NodeHandlersPanel` 的"异步补偿"实际仍在当前线程同步执行，仅决定是否向上抛错；扩展设置的"同步事务/异步补偿"下拉在 `BpmLifecycleHookDispatcher` 中**根本没有读取 `syncMode`**；`onApproveEnd/onTerminate` 的"失败阻断"会被最外层 `catch` 吞掉，无法回滚。
   - **P1 配置与实现分叉**：`processMonitor/ExtendSet.vue` 是过期副本（没有"全局业务联动"生命周期钩子），监控侧改流程模型时看不到也管不了钩子；`approver.vue` 打开节点抽屉时会用 `this.form.extendConfig = { formConfig }` 整体重置扩展配置再手工回填 4 个键，并强制 `directorMode = 1`。
   - **P1 许可合规风险**：引擎明显由 FlowLong 衍生（代码里 `flowLongEngine/flowLongContext` 命名遍布 core，README 写"集成 FlowLong"），但 core 仓库的 `NOTICE` 只有 Shengyu、对外宣称 Apache-2.0。**上线开源前务必核实 FlowLong 上游许可证（其发行版通常为 AGPL-3.0）并做替换或合规处理**；本报告不替代法务结论。

3. **与泛微的差距是"体系化"而非"单点功能"**：本项目在节点类型、矩阵、钩子、监控干预、审计上已有骨架，甚至矩阵"多结果列 + 试算 + 引用影响面"做得比很多开源引擎细；但泛微的护城河是 **权责表（Excel 导入）/流程片段/流程仿真测试/流程自动处理规则/版本留痕与回溯/分节点数据权限/督办与异常处理/配置体检** 这类"让运维敢自助改流程"的治理能力。本项目当前缺的正是"可验证、可回滚、可观测、可追责"这四件事。

---

## 1. 现状盘点：分层、依赖与代码规模

### 1.1 工程边界

| 层 | 模块 | 规模 | 职责 |
| :--- | :--- | :--- | :--- |
| 内核 | `shengyu-core` / `shengyu-spring-boot-starter-bpm` 1.0.1 | 192 文件 / 20,321 LOC | FlowLong 衍生引擎（流程定义、实例、任务、会签/或签/票签、驳回、跳转、加签、抄送、子流程、定时/触发任务、模型解析、表达式、缓存、矩阵规则引擎、内置动作执行器） |
| 业务编排 | `yubb-saas-pro` / `shengyu-module-bpm-biz` | 165 文件 / 14,941 LOC | 流程定义管理、表单模板/分类、监控、转办代理、前后置/生命周期钩子、触发器动作、矩阵 CRUD、数据源中心、定时调度 Job、审批页 API、App API |
| 契约 | `shengyu-module-bpm-api` | 16 文件 | 跨模块调用 `BpmProcessApi` 及 DTO/VO |
| 前端设计器 | `shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow` | 8,866 LOC | 仿钉钉风格流程设计器：审批/条件/并行/路由/子流程/延时/触发器/抄送/驳回/传阅节点 + 矩阵编辑 + 处理器配置 |
| 前端页面 | `views/bpm` | 约 40 个页面 | 流程创建（main/business/child）、表单设计、发起中心、待办/已办/我发起/抄送、流程监控、转办配置 |
| 测试 | core 1 个单测（316 行）+ biz 1 个单测（262 行） | 极少 | 只覆盖矩阵规则与钩子执行器的最小路径，无引擎态集成测试 |

依赖关系：`yubb-saas-pro` 通过 `shengyu-dependencies` 导入 `shengyu-core-bom` 使用已发布到 Maven 中央仓库的 `1.0.1` 制品（`io.github.jinzheyi:*`）；`shengyu-core` 本地仓库 `master-bpm` 分支最新提交为 `b6b1fce feat(bpm): 下沉多维审批矩阵引擎、前后置规则引擎与核心SPI`，即"正在从业务侧往核心侧搬"。业务工程当前引用的仍是已发布的 1.0.1，两边存在**已下沉但业务未切换**的窗口期。

### 1.2 已具备的流程引擎能力地图

| 能力域 | 具体能力 | 实现位置 | 现状判断 |
| :--- | :--- | :--- | :--- |
| 流程定义 | 版本化部署（active/inactive/history，`processVersion`，保存即生成新版本） | `ProcessServiceImpl.deploy` + `BpmProcessServiceImpl.saveDto` | 有，但无版本对比/一键回滚 UI，配置变更无审计 |
| 节点类型 | 发起人、审批人、条件分支、并行分支、路由分支（含包容分支 `inclusiveNodes`）、子流程、延时等待、延迟触发器、抄送/传阅、驳回分支、通过分支 | `scWorkflow/nodes/*` + core `TaskService` | 覆盖较全；"包容分支"藏在路由节点内部，可发现性弱 |
| 审批人 | 9 种 `NodeSetType`：指定成员/部门负责人/角色/发起人自选/发起人自己/分管领导/部门/指定候选人/审批矩阵 | `FlowTaskActorProvider` + `approver.vue` | 有；缺岗位、安全级别、表单人员字段、动作流找人（泛微有） |
| 多人审批 | 依次、会签、或签；后端枚举另有票签 `voteSign` 与 `passWeight`，前端 `examineModeOptions` 仅开放 1/2/3 | core `TaskServiceImpl` + `nodes/config.ts:152` | 票签后端有、前端未开放 |
| 驳回与回退 | 驳回策略 5 种（发起人/上一节点/指定节点/终止/父节点）+ 驳回后重审策略 3 种 | `config.ts` + `BpmProcessTaskServiceImpl.rejection` | 有；"定向驳回/重复提交节点"语义比泛微弱 |
| 运行干预 | 同意/驳回/拒签/撤回/撤销/终止/作废/唤醒/删除、跳转、加签减签、转交、委派、代理、认领、催办、批量审批、抄送/传阅 | `BpmProcessTaskServiceImpl`、`ProcessInstanceMonitorController` | 面很广，但权限与审计粒度不足 |
| 超时/SLA | 节点 `termAuto/term/termMode`；Job 支持 0 自动通过、1 自动拒绝、2 升级上级、3 自动转办；提醒 `remindTime`；发起人催办 60 分钟冷却 | `BpmTimerTaskJob`（397 行） | 后端支持 2/3 但前端只给 0/1；无工作日历接入（`DefaultWorkCalendarService` 为空壳风险，见 §2.6） |
| 子流程 | 主子流程入参/回写映射、生命周期联动、多实例裂变 | `subProcess.vue` + core `callProcess` | 已有，但缺少递归/循环挂载校验 |
| 节点子表单 | 审批节点挂附加子表单（单节点最多 1 个）、审批时回写主流程变量 | `approver.vue` + `BpmProcessTaskServiceImpl.extractSubFormWriteBackArgs` | 可用 |
| 触发器 | 节点级 `trigger` 节点：`http_webhook` / `spring_bean` / `datasource` / `system_log` / `@BpmAction` 业务动作；同步/异步；参数映射、出参回写 | `FlowTaskTrigger`（803 行）+ `trigger/*` | 功能齐、治理弱（见 §2.2/§2.3） |
| 前后置处理器 | 节点级 `preHandlers`/`postHandlers`：多情况条件（AND/OR）、动作类型同触发器、`onAction`（approve/reject/all）、`syncMode`、`onError`（block/ignore）、在线沙箱试算 | `BpmNodeHandlerExecutor`（156 行）+ `FlowTaskTrigger` + `NodeHandlersPanel.vue` / `HandlerRuleDialog.vue` | **核心卖点，但执行语义与 UI 承诺不一致**（见 §2.1） |
| 全局生命周期 | 扩展设置"全局业务联动"：`beforeSubmit` / `onStart` / `onApproveEnd` / `onTerminate`，每条规则同样支持多情况条件与动作 | `BpmLifecycleHookDispatcher`（208 行）+ `ExtendSet.vue` | 设计完整，但事件覆盖、事务/异步语义、表单取值时机有缺陷 |
| 多维审批矩阵 | `sy_bpm_matrix` + `sy_bpm_matrix_row`：条件维度（表单字段/`startDeptId`/`startUserId`/`amount`/`bizType`）、操作符（eq/ne/in/like/range/dept_tree）、多结果列 `outputs`、优先级命中、兜底审批人、停用降级、试算 `simulate`、引用影响面 `references`、二维编辑器、2 条健康检查 | core `BpmMatrixRuleEngine`（505 行）+ `BpmMatrixServiceImpl` + `Matrix*.vue` | 骨架完整，**企业级规则中心能力缺口大**（见 §2.4） |
| 动态数据源 | `DICT` / `SQL_QUERY` / `HTTP_API` / `SPRING_BEAN`，供触发器与处理器调用 | `BpmDataSourceServiceImpl` | 通用性强但安全边界不足 |
| 审计 | 运维干预审计 `sy_bpm_audit_log`（含 before/after 快照）；触发器/钩子统一写 `sy_bpm_trigger_log` | `BpmProcessMonitorServiceImpl.recordAuditLog`、`FlowTaskTrigger` | 审计模型混用、缺全局检索与告警 |
| 流程运营 | 流程分类、表单模板/分类、发起范围、流程管理员（`BpmProcessPermission` 仅控制"编辑审批"）、个人转办代理、流程监控指标条 | `ProcessController`、`TransferConfigureController`、`processMonitor/index.vue` | 有框架，权限维度不全 |

### 1.3 钩子/触发器的真实执行点（关键链路）

| 钩子 | 触发时机（代码位置） | 线程/事务 | 失败语义 |
| :--- | :--- | :--- | :--- |
| `beforeSubmit` | `BpmProcessServiceImpl.launchProcess()` → `bpmLifecycleHookDispatcher.executeBeforeSubmit()`（L462） | 同步，发起事务内 | 抛 `ServiceException` 阻断发起（有效） |
| `onStart` | core 发起流程 → `InstanceEventType.start` → Spring 事件 → `BpmLifecycleHookDispatcher.onInstanceEvent()` | **同步 `@EventListener`**，在 `startInstanceById` 事务内、**`saveForm()` 之前** | 阻断语义无效（外层 catch 吞） |
| 节点 `preHandlers` | core 创建任务 → `FlowTaskListener.notify(create/recreate/reApproveCreate)` → `BpmNodeHandlerExecutor.executePreHandlers()`（`FlowTaskListener.java:81`） | 同步，建任务事务内 | `block` 会抛错；`ignore` 失败写 `execStatus=2` 待重试 → **触发 §2.2 自动推进风险** |
| 节点 `postHandlers` | `BpmProcessTaskServiceImpl.execute()`（L1048）/`consent()`（L1269）/`rejection()`（L1347）/`refuse()`（L1365）在 `executeTask` 之后调用 | 同步，审批事务内 | `sync+block` 可回滚审批（有效）；`async` 实为同步+吞错 |
| `onApproveEnd` | `InstanceEventType.end/autoComplete` → 事件监听 | 同步 `@EventListener` | 阻断无效 |
| `onTerminate` | `rejectComplete/revokeComplete/timeoutComplete/autoReject` → 事件监听 | 同步 `@EventListener` | 阻断无效；`forceComplete/remove` 未映射 |
| 节点级 `trigger` 节点（`TaskType.trigger`） | core `TaskServiceImpl.executeTaskTrigger` → `FlowTaskTrigger.execute()` | 默认 `async`：`CompletableFuture.runAsync`（commonPool） | `failStrategy=block_and_retry` 才不 finish；默认 `ignore` |
| 审计/重试 | 所有以上写入 `sy_bpm_trigger_log`；`BpmTimerTaskJob.scanAndRetryFailedTriggers()` 每 30s 扫 `exec_status=2` 重试，最多 3 次 | 单机 `@Scheduled` + Redisson 锁 | 重试成功会尝试推进 `taskId` 关联待办（见 §2.2） |

---

## 2. 缺陷、风险与证据（按优先级）

> 行号基于 2026-12-18 工作区代码；core 路径省略前缀 `shengyu-core/shengyu-spring-boot-starter-bpm/src/main/java/com/shengyu/framework/bpm/`，biz 路径省略前缀 `shengyu-module-bpm/shengyu-module-bpm-biz/src/main/java/com/shengyu/module/bpm/`，前端路径省略前缀 `shengyu-ui/shengyu-ui-admin-vue3/src/`。

### 2.1 P0：正确性与安全

#### P0-1 节点前置处理器失败重试会"自动通过"待办（严重）
- 证据：
  - `framework/bpm/BpmNodeHandlerExecutor.java:53-56`：前置处理器把 `task.getId()` 作为 `taskId` 传入 `executeHookItem`；
  - `framework/bpm/FlowTaskTrigger.java:469-470`：日志落库 `logRecord.setTaskId(taskId)`；
  - `framework/bpm/FlowTaskTrigger.java:413-421` + `511`：非阻断失败调用 `markLogFailure(..., !throwOnFailure)` → `blockAndRetry=true` → `execStatus=2`、`nextRetryTime=+30s`；
  - `job/BpmTimerTaskJob.java:166-204` 扫描 `exec_status=2` 重试；
  - `framework/bpm/FlowTaskTrigger.java:340-347`：重试成功后，若 `taskId` 对应 `sy_bpm_task` 仍存在，则 `flowLongEngine.executeTask(pendingTask.getId(), ...)` 直接推进任务。
- 触发条件：任意节点配置了前置处理器（动作选 `datasource`/`http_webhook`/`spring_bean`，异常处理默认 `block`，运维改为"失败忽略"），该动作在首次执行时失败 → 30s 后重试成功 → **待办任务被系统自动执行（视为同意）**。
- 影响：审批结果被静默篡改，且审计记录上显示操作人为"0/触发器补偿重试"。
- 修复（立即）：`retryTriggerLog` 中的"推进待办"只对 `log_type=trigger` 且任务 `perform_type=trigger`（或显式标记）生效；日志表新增 `hook_type`（`trigger`/`pre`/`post`/`lifecycle`）与 `advance_task` 布尔位；更彻底的做法是钩子日志与节点触发器日志分表或分类型，重试只做动作重放，不做任务推进。

#### P0-2 BPM 管理端全线缺少接口鉴权
- 证据：`grep -rn "@PreAuthorize" shengyu-module-bpm` = 0；12 个 Controller 共约 127 个 `@XxxMapping`；同仓 `shengyu-module-system` 有 78 处 `@PreAuthorize`，全仓 349 处。`ProcessController` 的 `create/delete/update-state`、`BpmMatrixController.save/delete`、`BpmDataSourceController.create/execute`、`BpmTriggerController.test-hook/log retry`、`ProcessInstanceMonitorController.terminate/updateProcessModel/remove` 均无权限注解。
- 影响：任何登录用户（含普通员工/其他租户若租户校验疏漏）可修改流程定义、矩阵、数据源，甚至通过 `test-hook` 真实执行任意动作；开源后这是第一个被扫出来的漏洞。
- 修复：为每个管理端接口补 `@PreAuthorize("@ss.hasPermission('bpm:xxx:yyy')")`；对 `test-hook` 强制 `dryRun` 或独立权限 + 限流；对 App 端接口与 admin 端接口分路径鉴权；补租户隔离集成测试。

#### P0-3 触发器/数据源是"任意 SQL / 任意 Bean / 任意 URL"执行面
- 证据：
  - `service/impl/BpmDataSourceServiceImpl.java:44-45,147-160`：`SQL_QUERY` 仅用正则做 `SELECT` 开头与关键字黑名单校验，无表/列白名单、无租户条件注入、无 `LIMIT`；`NamedParameterJdbcTemplate` 直连业务库；
  - `framework/bpm/trigger/SpringBeanTriggerAction.java:55-76` 与 `BpmDataSourceServiceImpl.java:224-243`：`beanName + methodName` 反射，`HandlerRuleDialog.vue` 允许下拉 `allow-create` 手工输入任意 bean 名；
  - `HttpWebhookTriggerAction.java` 与 `BpmDataSourceServiceImpl.execHttp`：URL 无白名单/内网地址拦截（SSRF）；`resolvePlaceholders` 直接字符串替换 URL/Header（`${x}` 注入）；
  - `controller/admin/BpmTriggerController.java:93-104`：`/bpm/trigger/test-hook` 接受任意 `hookConfig` 且 `realExecute=true` 即真实调用，无权限注解、无限流。
- 修复：数据源/动作改为"注册制白名单"（只允许显式注册的 dsCode / Action 编码，禁止临时 bean 名与任意 SQL）；SQL 数据源增加数据源类型限定（只读库/只读账号）、表前缀白名单、租户列自动注入、强制 LIMIT；HTTP 增加域名白名单 + 出站代理 + 禁内网段；`test-hook` 的 `realExecute` 收敛为管理权限 + 审计 + 频率限制。

#### P0-4 异步执行不可靠、可能绕过事务
- 证据：`FlowTaskTrigger.java:161-176` 默认 `CompletableFuture.runAsync` 使用 ForkJoin commonPool，无线程池、无 MDC、无持久化 outbox；`asyncExec` 拿 Redisson 锁后在异步线程调用 `finish.apply(execution)`；日志 `initTriggerLog` 在异步线程内插入，若进程在 `CompletableFuture` 提交后崩溃，任务与日志全丢；`FlowTaskTrigger.java:207-224` 拿不到锁直接 `return`（静默丢弃本次执行，无补偿）。
- 修复：改为"事务内写 Outbox（`sy_bpm_hook_outbox`）→ 提交后由统一调度器消费"；固定线程池/消费组；幂等键（`instanceId + taskId + hookId + attempt`）；锁失败进入延迟重试队列而不是丢弃；`async` 任务不再在异步线程 `finish.apply(execution)` 推进引擎，改为"同步只记 outbox，流程推进由主线程完成"。

#### P0-5 开源许可合规（需法务核实）
- 证据：README 第 38 行"集成 FlowLong 工作流"；core 内 `BpmEngineImpl` 字段 `flowLongContext`、`TaskServiceImpl` 变量/注释 `flowLong`、biz 里 `flowLongEngine`/`flowlongMapper` 遍布；`shengyu-core/NOTICE` 仅 `Shengyu Core Copyright 2026 Shengyu Technology`；`yubb-saas-pro/LICENSE` 为 Apache-2.0。
- 风险：FlowLong（aizuda/flowlong）若为 AGPL-3.0，则基于其衍生的 `shengyu-spring-boot-starter-bpm` 以 Apache-2.0 闭源/开源分发均存在许可证冲突；即使为 Apache-2.0，也需保留版权与 NOTICE、标注修改。
- 建议：开源前完成上游许可证核实；若冲突，方案 A 取得商业授权，方案 B 以 BPMN/DMN 标准或自研状态机重写核心执行层（工作量大但可顺便清理命名与历史包袱）。

### 2.2 P1：语义失真与能力缺口

#### P1-1 "异步补偿"名不副实
- 节点后置处理器：`BpmNodeHandlerExecutor.java:100-101` 仅用 `syncMode` 计算 `blockOnErr`，**没有任何异步调度**；标注"异步补偿"的动作仍在审批线程同步执行，失败后只是"吞错 + 写待重试日志"。
- 生命周期钩子：`ExtendSet.vue:96-131` 对 `onStart/onApproveEnd/onTerminate` 显示"事务模式：同步事务/异步补偿"下拉（`show-sync-mode=true`），但 `BpmLifecycleHookDispatcher.java:173-175` **只读 `onError`，完全不读 `syncMode`**；所有阶段都是同步执行。
- 生命周期钩子"失败阻断"无效：`BpmLifecycleHookDispatcher.java:177-179` 最外层 `catch (Exception e) { log.error(...) }` 把 `throwOnErr` 抛出的异常吞掉，效果仅是"中断后续 hook"。
- 修复：把 `syncMode/onError` 做成运行时统一契约——同步 = 同事务，失败按 `onError` 回滚；异步 = 写 outbox，事务提交后异步消费，失败退避重试 + 死信 + 告警；生命周期"阻断"要么真正抛出到引擎事务，要么在 UI 上明确改名为"失败后停止后续规则"。

#### P1-2 钩子事件覆盖不全、取值时机有坑
- `onTerminate` 未覆盖 `InstanceEventType.forceComplete`、`remove`（`BpmLifecycleHookDispatcher.java:197-207` 只映射 5 种）；监控页"作废/删除/强制完成"路径的补偿钩子不会触发。
- 节点 `postHandlers` 只在同意/驳回/拒签/通用 execute 调用（`BpmProcessTaskServiceImpl.java:1048,1077,1269,1347,1365`）；跳转（`jump`）、加签（`appendNode`）、转交/委派/代理/认领、撤回/撤销、监控终止/改模型均不触发。运维按 UI 文案"审批提交（同意/驳回）后执行"理解，实际"退回/终止/撤销"不执行。
- `onStart` 时机：`BpmProcessServiceImpl.launchProcess()` 先 `startInstanceById`（内部发 `InstanceEventType.start`）再 `saveForm()`（L466-482）。`BpmLifecycleHookDispatcher` 在 start 监听里查 `sy_bpm_process_form` 拿不到刚落库的表单（虽可从实例变量兜底，但条件里引用表单字段存在取不到值的风险），且此时 `instanceId` 已可用但表单内容尚未落库。
- 修复：在引擎中定义稳定生命周期枚举（`beforeSubmit / afterStart / onTaskCreate / beforeTaskComplete / afterTaskComplete / onTaskReject / onTaskTransfer / onInstanceEnd / onInstanceTerminate / onInstanceRemove`），由内核在固定位置回调 SPI；`onStart` 改在表单落库后触发（或在 `launchProcess` 中显式调用）；UI 对每个钩子标注"触发时机 + 可阻断性 + 事务边界"。

#### P1-3 审计模型混用、可观测性弱
- `sy_bpm_trigger_log` 同时承载节点触发器、前后置处理器、生命周期钩子，字段无 `hook_type`/`phase`/`hook_id` 区分；`BpmNodeHandlerExecutor` 写入 `nodeName` 为"前置处理器:xxx/后置处理器:xxx"，运维在详情页"触发器审计日志"Tab 里看到的全叫"触发器"，无法一眼区分。
- 无跨实例的全局失败列表/告警/按流程节点统计成功率；重试仅"每 30s 扫 50 条"，无死信队列、无手动忽略/重放标记、无告警通知。
- 监控指标（`BpmProcessMonitorServiceImpl.getMonitorMetrics`）：仅 4 个指标；平均耗时取"最近 200 条已完成实例"，`avg > 8640000` 视为毫秒的兜底是硬编码猜测（L238-240），口径无法向客户解释；无节点级耗时、无积压趋势、无流程/组织/审批人维度 SLA。
- 修复：审计表按 `log_type` 拆分视图；增加 `trace_id`；监控指标改为 SQL 聚合（`AVG(TIMESTAMPDIFF)`），补充节点耗时、超时率、自动通过率、触发器成功率、积压 TopN；接入告警通道（站内信/邮件/企微/钉钉）。

#### P1-4 多维审批矩阵规则中心：骨架好，治理能力缺
已实现（值得肯定）：
- 多结果列（一张矩阵出多个职能审批人列）+ 节点指定 `targetOutputKey`；
- 维度操作符：eq/ne/in/like/range（开闭区间）/dept_tree（含下级，走 `BpmMatrixLookupSpi`）；
- 输出支持指定人、角色 `role:`、部门负责人 `dept_leader:`、动态 `dynamic:start_dept_leader` / `dynamic:start_dept_parent_leader`，并过滤离职/停用用户；
- 未命中/停用 → 兜底审批人；`simulate` 试算；`references` 引用影响面；编辑器有 2 条体检（全空兜底行前置、区间 min>max）。

缺口（对标泛微权责表/矩阵）：
1. **无条件组/OR/嵌套**：行内多维度只能 AND；`BpmMatrixRuleEngine.matchesAllConditions()` 没有 OR、没有条件分组、没有 `not_in/empty/not_empty/between`；多选字段（集合值）在 `matchIn` 里按单值 `String.valueOf(actual)` 比较，多选/明细表列会误判。
2. **无版本与生效期**：改规则立刻影响所有在途实例，无草稿/发布/回滚/生效时间；矩阵表无版本号、无变更审计（谁在何时改了哪一行）。
3. **无命中日志**：无法回答"这单为什么路由给张三"；`resolveMatrixActors` 只在未命中时 `log.warn`，不落库；排障只能让运维用 JSON 手工试算。
4. **校验弱**：只有 2 条前端提示；缺规则重叠检测、覆盖空洞检测、死规则（被前序全匹配行遮蔽）、输出为空检测、引用矩阵被删除的强约束（删除仅弹确认框，不检查 `references`）。
5. **查询性能与并发**：每次节点创建实时查库 2 次（矩阵 + 行），无缓存；`saveMatrix` 先 `selectOne` 判重再 `insert`，但 `sy_bpm_matrix` 只有普通索引 `idx_bpm_matrix_code`，**没有 `(tenant_id, matrix_code, deleted)` 唯一约束**（`sql/mysql/shengyu-saas.sql:2838-2856`），并发下可重复；`listMatrixReferences` 全量加载所有流程并逐个反序列化模型（`BpmMatrixServiceImpl.java:87-114`），流程多时是慢接口。
6. **录入效率**：无 Excel 导入导出（泛微权责表支持 Excel 导入）、无批量复制列/行、无常用维度模板；矩阵管理入口藏在"流程分组"页按钮（`views/bpm/flow/group/index.vue:13`），没有独立菜单与权限点。
7. **与"规则中心"名不符**：目前矩阵只是"审批人查找表"，不是统一规则中心；无法沉淀"费用标准/预算管控/合规校验"类业务规则（这些现在散落在各流程的 hooks 里，无法跨流程复用与统一维护——正是泛微"规则统一管控、跨流程复用"的卖点）。

#### P1-5 配置分叉、前端缺陷与代码质量
- **双份 ExtendSet**：`views/bpm/flow/create/components/ExtendSet.vue`（467 行，含全局业务联动）与 `views/bpm/flow/processMonitor/ExtendSet.vue`（584 行，**没有生命周期钩子**）；监控页 `approvedInfo.vue` 用后者编辑并保存 `processSetting`，导致运维在监控侧看不到/改不了 hooks，后续任一侧新增配置项都会漂移。
- **节点配置丢键**：`components/flowComponents/scWorkflow/nodes/approver.vue:494/499/512` 在 `show()` 里先 `this.form.extendConfig = { formConfig: operateTable }` 整体覆盖，再手工回填 `subFormConfig/preHandlers/postHandlers/matrixConfig` 四个键；任何未来新增的 `extendConfig` 键（如 `chainConfig`）会被静默丢弃。`approver.vue:538` 每次打开抽屉强制 `this.form.directorMode = 1`，会覆盖已保存的"连续主管终点"配置。
- **调试残留**：`approver.vue:452-455` `console.log(7777777)` 等；`ExtendSet.vue:305` `console.log('flowInfo1111===>', ...)`。
- **"Spring Bean 内部服务"下拉永远为空**：`controller/admin/BpmTriggerController.java:43` 用 `applicationContext.getBeansOfType(BpmAction.class)`，而 `BpmAction` 是 `@Target(ElementType.METHOD)` 的方法注解（`trigger/BpmAction.java`），不是 Bean 类型；真正扫描在 `FlowTaskTrigger.scanBpmActions()`（`@PostConstruct`）里。应改为返回 `flowTaskTrigger.listDynamicActionMetas()` 或扫描 `@BpmAction` 方法暴露的 beanName。
- **注释乱码/截断**：`common/enums/PerformType.java`（"会签 (可同时审批，每个人必须审批、过)"）、`NodeSetType.java`（"指定候、人"）、`FlowTaskActorProvider.java`（"审批人自、自选角"）、`BpmProcessSetting.java`（"配置前已发起ssss的申请"）等大量注释从提取工程带过来已损坏；开源后直接影响专业形象与二次开发体验。
- **命名与包结构**：core 中 `flowLongEngine/flowLongContext/flowlongMapper` 与类名 `Bpm*` 混用，模块包 `com.shengyu.framework.bpm` 与 Maven 坐标 `io.github.jinzheyi` 不一致（1.0.1 已发中央仓库，改名需升 2.0 并提供迁移说明）。

#### P1-6 测试与质量门禁
- 仅 2 个单测（`BpmMatrixAndRuleTest` 316 行 5~6 个用例；`BpmEndToEndHooksAndMatrixTest` 262 行 4 个用例），全部是 Mockito 单测，无数据库、无引擎执行态；会签/或签/驳回退回/跳转/加签/超时/定时/子流程/多租户/矩阵并发均无测试。
- 没有 CI 中的静态检查（注释编码、未用 import、`console.log`、缺失 `@PreAuthorize` 检查）。开源项目没有质量门禁会被迅速消耗信任。

### 2.3 P2：运维易用性与权限治理

- **无"发布前体检 + 仿真"**：保存/发布流程只做 `checkProcessModel` 基础结构校验（`BpmProcessServiceImpl.saveDto` → `checkProcessModel(rootNode)`），没有重复 nodeKey、不可达节点、审批人为空风险、矩阵未命中风险、动作缺参、子流程递归、表达式语法、数据源停用等检查；也没有"选一个人+一组表单数据，从头跑到尾看路径"的流程级仿真（泛微有自动化仿真测试、记录测试结果与异常）。
- **无配置版本对比与回滚**：后端有 `pageHistory`，前端未见版本对比/回滚/启停用说明；保存即生成新版本且新版本默认 `inactive`，运维需再点发布，缺少"草稿→校验→仿真→灰度→发布"的引导。
- **权限维度不全**：`BpmProcessPermission` 只有 `operateApproval/operateOwner/operateData` 三个位（`dal/dataobject/BpmProcessPermission.java`），且仅 `checkOperateApproval` 在保存/删除处被调用；流程查看/监控/导出、矩阵、数据源、触发器、表单模板均无独立权限点与授权范围（租户/部门/流程维度）；监控页"修改流程模型/修改表单"可绕过流程管理员校验。
- **设计器可发现性**：节点能力被塞进"审批人设置"抽屉的 4 个 tab（设置审批人/表单权限/操作权限/前后置处理器），前置与后置混在一个面板且术语与"触发器/生命周期钩子/业务联动"并存，运维很难建立心智模型；`ExtendSet.vue` 里还有大量 `v-if="false"` 的伪功能（撤销 31 天、代提交、批量处理、秒批提示、转发设置、效率统计）容易误导。
- **移动端/IM**：App 端有 Flutter BPM 页面，但未接入 IM 卡片微审批（泛微/企微场景标配）。

---

## 3. 与泛微流程引擎对比

> 泛微侧依据其公开资料整理：e-cology 9/10、e-Builder 流程引擎、E10 工作流程能力清单、E9 节点附加操作执行顺序（保存表单 → 节点后附加操作 → 生成编号 → 出口附加规则 → 节点前附加操作 → 插入操作者和签字意见）、E9 流程自动处理规则、矩阵取操作者与动作流找人等。

| 维度 | 泛微（E9/E10/e-Builder） | 本项目现状 | 差距评级 |
| :--- | :--- | :--- | :--- |
| 流程建模 | 浏览器图形化拖拽、BPMN2.0 规范、30+ 处理方式、流程片段、流程复制、批量参数维护、AI 语音建流程 | 仿钉钉 scWorkflow，约 11 类节点；无流程片段/批量参数/复制模板（仅克隆） | 中 |
| 节点操作者 | 人员/部门/角色/岗位/安全级别/表单字段（人员、部门、文档、项目、客户字段及其上级/下属）/矩阵/动作流找人/上级逐级审批 | 9 种 `setType`；无岗位、无安全级别、无表单人员字段驱动、无动作流找人、无"上级逐级直到某人" | 中偏弱 |
| 出口与条件 | 出口条件支持表单全字段 + 与/或 + 条件复制；出口附加规则；固定/动态并行、分流合流 | branch/routeBranch/parallelBranch/mergeBranch，统一条件构造器；无"出口附加操作"独立概念（用 trigger/路由近似） | 中 |
| 节点前后附加操作 | 明确的"节点前/节点后附加操作 + 出口附加规则"，有公开且固定的执行顺序；支持 Java Action 接口、SQL、Groovy、HTTP、复用旧 Action（DynamicAction 规则引擎） | pre/postHandlers + trigger + hooks 覆盖同类动作；但执行顺序/事务/异步语义未定义清楚，后置覆盖不全 | 中偏弱（能力有、语义弱） |
| 权责表/矩阵 | Excel 导入权责表批量生成/修改审批人与路径；矩阵操作者可取多条件字段/系统字段/指定对象；矩阵集中维护 | 二维矩阵编辑器、多结果列、试算、引用影响面、兜底审批人；缺 Excel 导入导出、条件组、版本、命中日志、覆盖分析 | 中 |
| 流程自动处理 | 允许自动批准开关 + 完整条件集（非测试、仅一个操作者且批准过、无可编辑字段、会签/依次不允许、60s 防循环等）；自动提交 | 仅 `repeatOperateSkip` 三档"重复审批人跳过" | 弱 |
| 版本与留痕 | 流程配置版本管理、快速切换、配置留痕与回溯、流程日志、表单日志 | 引擎有 `processVersion` 与历史版本记录；无配置变更审计、无版本对比/回滚 UI、无表单字段级日志 | 中 |
| 测试与仿真 | 自动化仿真测试：模拟人员权限、自动判断条件、记录结果与异常；流程测试 | 仅单条 hook 沙箱试算、矩阵单次试算；无流程级仿真 | 弱 |
| 流程监控与干预 | 多维监控权限、强制收回/归档/干预/异常处理、催办/督办、超时按规则提醒、意见代录、流程水印、二次身份校验、流程数据保护 | 监控首页 + 指标条 + 终止/作废/唤醒/删除/改表单/改模型/转交/跳转/抄送 + 干预审计 + 催办；无督办、意见代录、水印、二次校验、自动处理规则 | 中 |
| 集成与驱动 | Action 接口、动作流（可视化编排）、ESB、连接器、集成中心、统一 API 网关（鉴权限流监控） | `datasource`（SQL/HTTP/Bean/DICT）+ `@BpmAction` + `http_webhook`；无连接器、无编排、无验签/限流/出站治理 | 中（治理弱） |
| 权限体系 | 发起/审批/共享/监控/维护分权；字段级权限；节点数据权限；子单位分权管控 | 发起范围 + `BpmProcessPermission`（仅编辑位）+ 字段 只读/编辑/隐藏（无必填）；审批/监控/导出无细粒度权限；BPM 接口无 `@PreAuthorize` | 弱 |
| 用户侧体验 | 批量操作、移动端/PAD 自适应、企微/微信外发、邮件审批、打印模板、个性签名、意见评论 | 批量审批、打印组件、Flutter App BPM；无 IM 卡片、无邮件审批、无意见评论/签名 | 中 |
| 运维可观测 | 流程绩效报表、效率诊断、多维度分析、瓶颈识别 | 4 个指标 + 平均耗时口径粗糙；无节点耗时/积压趋势/按流程组织人维度报表、无告警 | 弱 |

**一句话**：本项目"能做出来的流程"已经不少，但"运维敢不敢自己改流程、出了问题能不能定位、改错了能不能回滚"这三件事距离泛微还有明显差距。

---

## 4. 向 `shengyu-core` 抽取通用能力的建议

> 判断标准：是否与"圣钰 SaaS 业务/租户/组织/通知/表单模板"耦合；第三方业务系统复用是否需要该能力。

### 4.1 建议下沉清单（高价值）

| # | 能力 | 现位置 | 目标 core 形态 | 解耦要点 |
| :--- | :--- | :--- | :--- | :--- |
| 1 | 钩子/触发器运行时（条件评估 + 动作路由 + 审计 + 重试） | biz `FlowTaskTrigger`（803 行）、`BpmRuleConditionEvaluator`（core 已有）、`BpmBuiltinActionExecutor`（core 已有） | `BpmHookRuntime` + `BpmHookDefinition` + `BpmActionExecutor` SPI + `BpmHookLog` 实体/Mapper + 重试调度 | `BpmTriggerLog` 上移 core（`hook_type/phase/hook_id/advance_task` 字段）；`BpmAction`/`BpmTriggerActionHandler` 上移 core；去掉对 `BpmProcessFormExtMapper` 的直接依赖，改为 `BpmFormDataSpi`（读写实例表单字段） |
| 2 | 节点前后置 + 生命周期钩子调度 | biz `BpmNodeHandlerExecutor`、`BpmLifecycleHookDispatcher`、`FlowTaskListener` 里的调用 | 由**引擎内核**在标准生命周期点回调 `BpmLifecycleHookSpi`（而不是业务侧自己串联）；core 定义 `BpmLifecyclePhase` 枚举与执行语义（sync/async、block/ignore） | 生命周期点覆盖 taskCreate/beforeComplete/afterComplete/reject/transfer/terminate/remove；内核保证 `onStart` 在表单持久化之后 |
| 3 | 动作型数据源注册中心 | biz `BpmDataSourceServiceImpl` + `DataSourceTriggerAction` + `SpringBeanTriggerAction` + `HttpWebhookTriggerAction` + `SystemLogTriggerAction` | core `BpmDataSourceRegistry` + `BpmDataSourceProvider` SPI；内置 SQL/HTTP/Bean/Log 四类执行器（只读、白名单、租户列注入）+ DICT 通过 SPI 由业务提供 | `platform_dict_data` 表名硬编码改为 `BpmDictProvider` SPI；业务侧数据权限/租户通过 core 现成的 tenant starter 与 SPI 注入 |
| 4 | 多维规则引擎增强与矩阵管理 | core `BpmMatrixRuleEngine`（已下沉）+ biz `BpmMatrixServiceImpl` CRUD | core `BpmMatrixService`（CRUD + 引用扫描，依赖 core `BpmProcess`/`ProcessModel` 可下沉）；增强条件组/版本/命中日志/缓存/校验器 | 引用扫描改为只查激活/草稿流程的 `modelContent` 并缓存；DB 加 `(tenant_id, matrix_code, deleted)` 唯一索引；命中日志 `sy_bpm_matrix_hit_log` |
| 5 | 定时调度（timer/trigger/重试/超时） | biz `BpmTimerTaskJob`（397 行） | core `BpmScheduler`：到期 timer/trigger 推进、hook outbox 消费、重试退避、死信；business 侧只保留"提醒/催办/升级转办"（依赖通知与组织） | 拆分"引擎调度"与"运营通知"；调度器用 `JobLock`/Redisson + 分片/租户游标，避免单机 `LIMIT` 扫表 |
| 6 | 建模校验与仿真器 | 前端零散校验 + 后端 `checkProcessModel` | core `ProcessModelValidator`（结构/可达性/空审批人/矩阵引用/子流程环/数据源可用性）+ `ProcessSimulator`（给定表单数据+操作人，输出执行路径与每步审批人） | 校验器通过 SPI 查询矩阵/数据源/组织；仿真器不写库，复用引擎纯计算部分 |
| 7 | 统一审计事件 | biz `BpmAuditLog` + `sy_bpm_trigger_log` | core `BpmAuditEvent`（instance/task/node/action/operator/before/after/traceId）+ 查询 API | 运营审计（干预）与执行审计（hook/trigger）分表或加 `category` 字段，便于第三方系统按需落库 |
| 8 | 组织查询 SPI 扩展 | core `BpmMatrixLookupSpi`（已有，但只有 dept 祖先/角色用户/部门负责人/用户名校验） | 扩展为 `BpmOrgSpi`：岗位、职级、安全级别、表单人员字段→上级/下属/本部门、动作流找人 | 业务侧用 `AdminUserApi` 等实现；第三方按自己的组织模型实现 |

### 4.2 必须留在业务系统（不要下沉）

- 用户/部门/角色/岗位/通知/IM 的具体实现（`AdminUserApi`、`NotifyMessageSendApi`、`BpmSystemUserHelper`）；
- `LeaveBalanceBpmAction` 等具体业务动作与业务表；
- 表单模板/表单分类/流程分类/流程权限/发起范围/流程门户（产品级配置）；
- 监控指标、转办代理、催办、通知模板、App/开放 API 适配层；
- 多租户与安全上下文的适配细节（core 通过可选 starter/SPI 获取，不直接依赖 `SecurityFrameworkUtils` 之外的业务类）。

### 4.3 抽取前必须解决的架构问题

1. **SPI 形同虚设**：`BpmLifecycleHookSpi`、`BpmNodeHandlerSpi`、`BpmMatrixLookupSpi` 在 core 里只定义接口，调用方全在 biz（`BpmEngineImpl`/`TaskServiceImpl` 里检索不到这些 SPI 的引用）。下沉前应让内核真正驱动它们，否则第三方接入 core 后拿不到钩子能力。
2. **业务表名硬编码**：`platform_dict_data`（`BpmDataSourceServiceImpl.execDict`）、`sy_bpm_process_form`（`FlowTaskTrigger.syncFormFields`）、`system_notify_template`（SQL 脚本）——前两者需 SPI 化。
3. **业务语义泄漏到 core 实体**：`BpmProcess`/`BpmProcessSetting` 里混有 `repeatOperateSkip`、`lifecycleHooks` 这类产品语义可保留，但要文档化契约；`BpmTriggerLog` 属于 core 的能力却放在 biz。
4. **版本与兼容**：core 1.0.1 已发中央仓库，任何包名/接口调整需升 2.0，并给业务侧留 adapter；建议先把"能力上移 + 旧类 `@Deprecated` 转发"做一版 1.1.0，再在 2.0 清理命名。
5. **许可与命名清理**（见 P0-5）。

**建议抽取顺序**：① 审计/钩子日志模型 → ② 钩子运行时 + 动作 SPI → ③ 定时调度拆分 → ④ 数据源注册中心 → ⑤ 矩阵管理/校验器 → ⑥ 仿真器。

---

## 5. 改造路线图（目标：运维易用 + 专业企业级）

### Phase 0｜开源前止血（1–2 周，P0）
- 修复 P0-1（重试不再推进待办）；为 BPM 全部管理端接口补 `@PreAuthorize` 与权限点；`test-hook` 收紧为 `dryRun` 或独立权限 + 限流；数据源/Bean/HTTP 改为注册制白名单 + 出站域名白名单 + SQL 租户注入与 LIMIT。
- 删除 debug 日志与 `v-if="false"` 伪功能或标注；修复 `listBeans()`；统一 `ExtendSet`（删除监控侧副本）；修复 `approver.vue` 重置 `extendConfig` 与 `directorMode` 覆盖。
- 核实 FlowLong 许可并完成 NOTICE/声明/替换决策；清理乱码注释；补 CI 质量门禁（编码、`@PreAuthorize` 扫描、禁止 `console.log`、单测覆盖率阈值）。

### Phase 1｜钩子语义与可靠性（3–4 周，P1）
- 建立统一 Hook Pipeline：`HookType × Phase × ExecMode(sync|async) × FailurePolicy(block|ignore|retry)` 四维契约；同步同事务、异步走 Outbox（事务提交后消费，幂等键，指数退避，死信，告警），锁失败入队不丢。
- 生命周期点补齐（包含 jump/appendNode/transfer/terminate/remove，`onStart` 移到表单落库后）；UI 每个钩子显示"触发时机 / 是否可阻断 / 事务边界 / 预计耗时"。
- `sy_bpm_trigger_log` 增加 `hook_type/phase/hook_id/trace_id`，详情页区分展示；新增全局"钩子/触发器执行中心"（按流程/节点/动作/状态筛选、批量重试、忽略、重放、导出）。

### Phase 2｜矩阵规则中心升级为"规则中心"（4–6 周）
- 规则版本化：草稿/发布/生效期/回滚；矩阵变更独立审计；命中日志落库（instanceId、matrixCode、rowId、入参快照、出参、耗时），流程详情可溯源"为什么是这个人"。
- 条件模型升级：条件组（AND/OR 嵌套）、补齐操作符、多值字段（多选/明细列）、组织/岗位/人员字段维度、日期与金额币种、表达式；同时把"预算/费用标准/合规校验"等跨流程规则沉淀为可复用规则集（供前置校验与分支共用）。
- 规则治理：重叠/空洞/死规则/空输出/未引用体检；Excel 导入导出（对标权责表）；批量仿真；缓存（租户+code 版本驱动失效）；唯一索引 `(tenant_id, matrix_code, deleted)`。

### Phase 3｜运维工作台（4–6 周）
- **发布前体检 + 流程仿真**：一键检查（结构/可达/空审批人/矩阵引用/数据源/子流程环/条件覆盖）+ "表单数据+操作人"跑完整路径与各节点审批人。
- **版本管理**：版本列表、结构 diff、一键回滚/切换、灰度生效（按发起范围/时间窗）。
- **可观测**：节点耗时漏斗、超时率、自动通过率、触发器成功率、积压趋势、按流程/组织/审批人 SLA 报表；告警接入；指标口径写入文档。
- **权限与分权**：流程查看/监控/维护/导出、矩阵、数据源、触发器独立权限点与授权范围；监控页干预操作复用流程管理员校验。
- **设计器易用性**：节点配置向导（"审批人 → 表单权限 → 操作权限 → 前后置 → 保存"完成度校验）、变量/字段引用索引与冲突提示、场景模板（审批/多级会签/财务联动）、流程片段复用。

### Phase 4｜core 2.0 抽取落地（与 Phase 1–3 并行推进）
- 按 §4.1 顺序上移能力，业务模块只保留 SPI 实现与业务动作；以"第三方 demo 工程只引 `shengyu-core-bom` + 实现 2~3 个 SPI 即可跑通发起-审批-回调"作为验收标准（建议加契约测试 consumer）。

---

## 6. 关键文件索引（便于复核）

| 主题 | 路径 |
| :--- | :--- |
| 引擎内核 | `shengyu-core/.../bpm/core/core/BpmEngineImpl.java`、`core/impl/TaskServiceImpl.java`、`core/impl/RuntimeServiceImpl.java`、`spring/autoconfigure/ShengyuBpmAutoConfiguration.java` |
| 矩阵引擎 | `shengyu-core/.../bpm/core/matrix/BpmMatrixRuleEngine.java`、`core/rule/BpmRuleConditionEvaluator.java`、`core/rule/BpmBuiltinActionExecutor.java` |
| 钩子运行时 | `biz/.../framework/bpm/FlowTaskTrigger.java`（L161-176 异步、L207-235 锁、L340-347 重试推进、L433-518 钩子执行、L524-576 试算） |
| 前后置 | `biz/.../framework/bpm/BpmNodeHandlerExecutor.java`（L36-117）、`biz/.../framework/bpm/FlowTaskListener.java`（L78-83） |
| 生命周期 | `biz/.../framework/bpm/BpmLifecycleHookDispatcher.java`（L55-207）、`service/impl/BpmProcessServiceImpl.java`（L410-482） |
| 任务审批 | `biz/.../service/impl/BpmProcessTaskServiceImpl.java`（L1040/1225/1323/1354/1403/1432） |
| 定时调度 | `biz/.../job/BpmTimerTaskJob.java`（L93-113、L165-204、L209-337、L339-396） |
| 数据源/动作 | `biz/.../service/impl/BpmDataSourceServiceImpl.java`、`biz/.../framework/bpm/trigger/*`、`biz/.../controller/admin/BpmTriggerController.java` |
| 矩阵业务 | `biz/.../service/impl/BpmMatrixServiceImpl.java`、`biz/.../framework/bpm/FlowTaskActorProvider.java`（L323-367） |
| 审批人解析 | `biz/.../framework/bpm/FlowTaskActorProvider.java`（L112-232） |
| 监控 | `biz/.../service/impl/BpmProcessMonitorServiceImpl.java`（L71-244） |
| 建表语句 | `sql/mysql/shengyu-saas.sql:2761-2885`（datasource/trigger_log/audit_log/matrix/matrix_row） |
| 前端设计器 | `shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow/**` |
| 前端扩展设置 | `views/bpm/flow/create/components/ExtendSet.vue`、`views/bpm/flow/processMonitor/ExtendSet.vue`、`views/bpm/flow/processMonitor/approvedInfo.vue` |
| 前端处理器/矩阵 | `components/flowComponents/scWorkflow/components/{NodeHandlersPanel,HandlerRuleDialog,MatrixConfigPanel,MatrixEditorDialog,MatrixManagerDrawer}.vue` |
| 前端节点 | `components/flowComponents/scWorkflow/nodes/{approver,trigger,branch,routeBranch,subProcess,delayProcess}.vue`、`nodes/config.ts` |
| 现有测试 | `core/.../matrix/BpmMatrixAndRuleTest.java`、`biz/.../BpmEndToEndHooksAndMatrixTest.java` |
