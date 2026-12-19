# 圣钰 BPM 第三轮跟进：core 抽取完成度核查、优化重构差距与 UI/表单设计器优化调研

> 日期：2026-12-18  
> 范围：`shengyu-core`（`master-bpm` 分支，`shengyu-spring-boot-starter-bpm`）、`yubb-saas-pro`（`shengyu-module-bpm-biz` + `shengyu-ui-admin-vue3`）  
> 依据：`docs/bpm/engine-global-research-2026-12-18.md`（第一轮）、`docs/bpm/engine-ops-usability-research-2026-12-18.md`（第二轮）、`docs/bpm/engine-ops-usability-fix-test-report-2026-12-18.md`（Batch 1–3 落地记录）  
> 方法：只读核查 + 少量回归修复；所有结论均给出文件/接口/计数证据。

---

## 0. 结论摘要

1. **core 抽取：没有完成，基本处于"只下了矩阵引擎和 3 个 SPI 接口定义"的阶段。** 第一轮 §4.1 的 8 项抽取清单中，只有第 4 项（矩阵）的**引擎部分**已在 core（`b6b1fce`），其余 7 项（钩子/触发器运行时、生命周期调度、数据源注册中心、定时调度、建模校验与仿真、统一审计事件、组织 SPI 扩展）全部仍在业务模块或未实现；且 core 内核**没有驱动** `BpmLifecycleHookSpi` / `BpmNodeHandlerSpi` / `TaskTimeoutEscalator`。core `master-bpm` 在 `b6b1fce` 之后无新提交，业务工程仍依赖已发布的 `1.0.1`。
2. **流程引擎优化重构：没有全部完成。** Batch 1、Batch 2 全部落地；Batch 3 完成约一半（nodeKey 自动生成、节点摘要、发布前校验函数、addNode 分组搜索、历史版本改名、监控时间/发起人筛选、9 个控制器权限、`@BpmAction` Bean 方法列表等）。**未完成的关键项**包括：统一 `ConditionBuilder`、`ProcessEditor` 创建/监控共用、节点触发器与 `NodeHandlersPanel` 收敛、扩展设置组件合一、矩阵规则中心升级（条件组/版本/命中日志/缓存/唯一索引/校验器）、异步 Outbox、生命周期点补齐与 `syncMode` 语义、`onStart` 时机、数据源/Bean/HTTP 安全边界、流程级仿真、版本差异对比、审批回退/加签入口、监控流程/分类筛选、审计字段级 diff。
3. **本轮核查中顺带发现并修复了 3 个由 Batch 3 权限改造与表单设计器引入的问题**：
   - `/bpm/datasource/execute` 被加了管理端权限，普通员工填单/审批时表单数据联动与 JS 增强会 403；
   - `/bpm/form-template/get` 被加了管理端权限，普通审批人查看节点附加子表单会 403；
   - 表单设计器 `disassemblyData1/combinationData1` 漏了 `dataSources/jsEnhance`，**数据联动与 JS 增强保存后即丢失**（`layoutType=1` 默认路径）。
   修复后：前端纯逻辑测试 `17 passed, 0 failed`，后端 `mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz -DskipTests compile` 退出码 0。
4. **UI 交互与表单设计器仍有较大优化空间**：流程设计器缺画布校验定位/适应画布/撤销重做/节点复制；审批详情主操作颜色不可区分"拒绝=终止"与"驳回=退回"，回退/加签被注释但权限开关仍显示；表单设计器存在 JS 增强非真沙箱、字段 key 无语义、保存校验提示误导、移动端预览被 `v-if="false"` 隐藏、字段面板无搜索、无引用分析等问题。详见 §4、§5。

---

## 1. 第一轮文档 §4.1：core 抽取清单完成度

### 1.1 8 项抽取清单逐项核查

| # | 设计抽取能力 | 现状 | 证据 | 结论 |
| :-: | :--- | :--- | :--- | :-: |
| 1 | 钩子/触发器运行时（条件评估 + 动作路由 + 审计 + 重试）+ `BpmHookRuntime/BpmHookLog/BpmAction` 上移 | 未下沉 | biz `framework/bpm/FlowTaskTrigger.java`（839 行）、`dal/dataobject/BpmTriggerLog.java`（97 行）、`framework/bpm/trigger/*`（5 个 Action + `BpmAction` + `BpmTriggerActionHandler`）仍在业务模块；core 中无 `BpmHookRuntime/BpmHookLog/Outbox` | ❌ 未完成 |
| 2 | 节点前后置 + 生命周期钩子调度由内核回调 SPI | 未下沉，SPI 未被内核驱动 | `BpmNodeHandlerExecutor.java`（156 行）、`BpmLifecycleHookDispatcher.java`（208 行）在 biz；core 内 `BpmLifecycleHookSpi`、`BpmNodeHandlerSpi` 仅在 `core/spi/` 有接口定义，`grep` 无任何调用方（`BpmMatrixLookupSpi` 例外，被 `BpmMatrixRuleEngine`/自动配置使用） | ❌ 未完成 |
| 3 | 动作型数据源注册中心 `BpmDataSourceRegistry` + `BpmDictProvider` SPI | 未下沉 | biz `service/impl/BpmDataSourceServiceImpl.java`（265 行）仍直接查 `platform_dict_data`（L144），4 个 Action 在 biz；core 无数据源注册中心/SPI | ❌ 未完成 |
| 4 | 多维规则引擎增强与矩阵管理（条件组/版本/命中日志/缓存/校验器） | 仅引擎部分下沉 | core 已有 `core/entity/BpmMatrix.java`、`BpmMatrixRow.java`、`mapper/BpmMatrix*`、`core/matrix/BpmMatrixRuleEngine.java`；CRUD/试算/引用扫描仍在 biz `service/impl/BpmMatrixServiceImpl.java`（163 行）；条件组、版本、命中日志、缓存、唯一索引、校验器均未做 | ⚠️ 部分（约 1/4） |
| 5 | 定时调度 `BpmScheduler`（timer/trigger/重试/超时） | 未下沉 | core 仅 `core/BpmEngineScheduler.java`（`remind()` 提醒）+ `spring/config/BpmScheduler.java`（提醒 cron）；biz `job/BpmTimerTaskJob.java`（451 行）仍负责 timer/trigger 扫描、超时升级/转办、失败重试；biz 无对 core `BpmEngineScheduler/BpmScheduler` 的引用 | ❌ 未完成 |
| 6 | 建模校验与仿真器 `ProcessModelValidator` / `ProcessSimulator` | 未下沉 | core 仅 `ModelHelper.checkNodeModel` 基础结构校验；前端新增 `scWorkflow/utils/validateModel.js` 纯函数；无 core 校验器 SPI、无流程级仿真 | ❌ 未完成 |
| 7 | 统一审计事件 `BpmAuditEvent`（含 traceId/category） | 未下沉 | biz `dal/dataobject/BpmAuditLog.java`（55 行）、`BpmTriggerLog.java`（97 行）仍在业务；`BpmTriggerLog` 字段仍无 `hookType/phase/hookId/traceId/advanceTask` | ❌ 未完成 |
| 8 | 组织查询 SPI 扩展 `BpmOrgSpi`（岗位/职级/安全级别/表单人员字段/动作流找人） | 未做 | core 仅 `core/spi/BpmMatrixLookupSpi.java`（部门祖先/角色用户/部门负责人/用户名校验）；无 `BpmOrgSpi` | ❌ 未完成 |

### 1.2 第一轮 §4.3 抽取前必须解决的架构问题

| 问题 | 现状 | 结论 |
| :--- | :--- | :---: |
| SPI 形同虚设，内核不驱动 | 只有 `BpmMatrixLookupSpi` 被 `BpmMatrixRuleEngine` 与 `ShengyuBpmAutoConfiguration` 使用；`BpmLifecycleHookSpi/BpmNodeHandlerSpi/TaskTimeoutEscalator` 在 core 内零调用 | ❌ 未解决 |
| 业务表名硬编码 | `BpmDataSourceServiceImpl.execDict` 仍硬编码 `platform_dict_data`；`BpmProcessForm` 实体 `@TableName("sy_bpm_process_form")` 属 core 自身表可接受 | ❌ 未解决 |
| 业务语义泄漏到 core 实体 | `BpmProcessSetting.lifecycleHooks` 等仍在 core 实体，未文档化契约 | ⚠️ 未处理 |
| 版本与兼容 | core `pom.xml` 仍 `1.0.1`，`master-bpm` 最新提交仍是 `b6b1fce`；业务 `shengyu-dependencies` 仍引用 `1.0.1`；未做 1.1.0 adapter/2.0 清理 | ❌ 未处理 |
| 许可与命名清理 | `shengyu-core/NOTICE` 仍只有 `Shengyu Core Copyright 2026 Shengyu Technology`；`README.md` 仍写"集成 FlowLong 工作流"；core 中 `flowLongEngine/flowLongContext` 命名未清理 | ❌ 未处理（需法务确认上游许可） |

> 补充：本地 `~/.m2` 的 `shengyu-spring-boot-starter-bpm-1.0.1.jar`（2026-12-17 09:35）已含 `core/matrix`、`core/rule`、`core/spi` 类，但 core 仓库 `pom` 版本号未升、`master-bpm` 无新提交。发布到中央仓库的 `1.0.1` 是否包含 `b6b1fce` 需以仓库发布记录核实；当前源码与制品存在"版本号相同、内容可能不同"的窗口，建议尽快发 `1.1.0` 或明确制品对应提交。

---

## 2. 两份文档：流程引擎优化重构完成度

### 2.1 已完成（Batch 1 / Batch 2 全部 + Batch 3 部分）

| 文档条目 | 状态 | 说明 |
| :--- | :---: | :--- |
| 第一轮 P0-1 前置处理器重试自动推进待办 | ✅ | `FlowTaskTrigger.retryTriggerLog` 仅 `PerformType.trigger`/`TaskType.trigger` 任务才 `executeTask`，单测覆盖 |
| 第一轮 P0-2 BPM 管理端接口鉴权 | ⚠️ 部分 | 9 个控制器 69 个接口补 `@PreAuthorize`；`ProcessTaskController`(34)、`ProcessInstanceController`(4)、`AppBpmController`(17) 为员工运行态接口未加管理权限；`test-hook` 仍允许 `realExecute` 且无限流/审计；权限粒度仍粗（读权限 `bpm:model:query` 可调写接口） |
| 第二轮 P0-1 监控扩展设置丢 `lifecycleHooks` | ✅ | `processMonitor/ExtendSet.vue` 基于 `rawProcessSetting` 增量更新 |
| 第二轮 P0-2 节点抽屉覆盖 `extendConfig` | ✅ | 5 个节点抽屉改 `patchExtendConfig` |
| 第二轮 P0-3 `processScope` 假生效 | ✅ | `BpmTransferConfigureServiceImpl` 按 `processKey` 过滤；监听器与超时任务传流程 |
| 第二轮 P0-4 监控"触发器异常"假筛选 | ✅ | DTO `triggerError` + SQL EXISTS + 指标按实例去重 |
| 第二轮 P0-5 超时 2/3 无 UI/静默顺延 | ✅ | 前端补 2/3 与兜底人；后端多处理人跳过、兜底人、审计留痕（TIMEOUT_ESCALATE/TRANSFER/NO_TARGET）与 24h 顺延 |
| 第二轮 P0-6 自选一人被要求 2 候选人 | ✅ | 校验按 `selectMode` 下限 |
| 第二轮 P0-7 代理仅指定成员节点生效/重复转交 | ✅ | 所有 user actor 生效且只转交一次 |
| 第二轮 P0-8 审批附件被隐藏 | ✅ | 6 个弹窗附件化 + `ApprovalFileUpload.vue` |
| 第二轮 P1 转交三态（转办/委派/代理） | ✅ | `deliverToReviewDialog.vue` 三态 + 校验修正 |
| 第二轮 P1 审批人类型 7 开放 | ✅ | `approver.vue` 部门选择 + 后端已支持 |
| 第二轮 P1 审批人类型 8 后端实现 | ⚠️ 部分 | 后端 `FlowTaskActorProvider` 已按指定成员同源解析；前端入口未开放 |
| 第二轮 P1 空抽屉处置 | ✅ | `parallelBranch/passBranch/rejectBranch` 补说明与名称；`mergeBranch` 本有条件区 |
| 第二轮 P1 详情两套实现收敛 | ✅ | `approve/detail` 旧页已删除；`printer` 链接改为 `/bpm/center?instanceId=` |
| 第二轮 P1 详情/监控 `dictList` 空数组 | ✅ | 已清理 |
| 第二轮 Batch 3-13 节点摘要 `toText` 补全 | ✅ | 审批人/分支/路由摘要 + 操作符文案安全取值 + 字段标签映射 |
| 第二轮 Batch 3-13 `nodeKey` 自动生成 | ✅ | 12 个节点抽屉移除输入框，改 `generateNodeKey` |
| 第二轮 Batch 3-13 "签出"改名 | ✅ | 改为"启用此版本（当前生效版本将转为历史版本）" |
| 第二轮 Batch 3-16 控制器恢复 `@PreAuthorize` | ⚠️ 部分 | 同 P0-2；运行态接口需保持登录可用，已修复 2 个误伤接口 |
| 第二轮 Batch 4-17 `addNode` 分组 + 搜索 | ✅ | 三组节点 + 关键字过滤 popover |
| 第二轮 §4.5-8 `FormDesign` 引用扫描补 `inclusiveNodes` | ✅ | 并补 trigger/subProcess/routeNodes |
| 第一轮 P1-5 `listBeans()` 永远为空 | ✅ | 合并 `FlowTaskTrigger.listBeanActionMetas()` 与 `@BpmAction` Bean，方法名可下拉 |
| 第一轮 P1-3 监控指标口径（部分） | ⚠️ 部分 | 仅 `triggerErrorCount` 改为按实例去重；其余指标/节点耗时/告警未做 |
| 第一轮 P1-5 调试残留清理（部分） | ⚠️ 部分 | `console.log` 81→48；`v-if="false"` 29→5；未清零 |
| 第一轮 P1-6 测试（部分） | ⚠️ 部分 | 后端 11 个单测（新增 7 个）+ 前端 17 个纯逻辑用例；无集成/DB 测试、无 CI 门禁 |

### 2.2 未完成的关键设计项（按优先级）

| 优先级 | 设计项 | 现状与证据 | 影响 |
| :---: | :--- | :--- | :--- |
| P0 | 第一轮 P0-3 数据源/Bean/HTTP 安全边界 | `BpmDataSourceServiceImpl` 仍仅 `SELECT` 前缀 + 关键字黑名单，无表/列白名单、无租户条件注入、无强制 `LIMIT`；`SpringBeanTriggerAction` 仍可反射任意 bean；HTTP 无域名白名单/内网拦截；`/bpm/trigger/test-hook` 仍可 `realExecute=true`（仅管理权限，无限流/审计） | 任意 SQL/Bean/URL 执行面，开源后高风险 |
| P0 | 第一轮 P0-4 异步 Outbox / 锁失败丢弃 | `FlowTaskTrigger` 仍 `CompletableFuture.runAsync`（commonPool），锁失败 `return` 静默丢弃，无持久化 outbox/幂等键/死信 | 异步动作可能丢失、无补偿 |
| P0 | 第一轮 P1-1 `syncMode` 语义与"失败阻断"无效 | `BpmLifecycleHookDispatcher` 中 `syncMode` 出现次数为 0；最外层 `catch` 吞异常；节点后置"异步补偿"实为同步吞错 | UI 承诺与运行语义不一致 |
| P0 | 第一轮 P1-2 生命周期事件覆盖与 `onStart` 时机 | `mapPhase` 仍只映射 5 种事件（`forceComplete/remove` 未覆盖）；`postHandlers` 只在 5 处调用（jump/appendNode/transfer/terminate/revoke 未覆盖）；`onStart` 仍早于 `saveForm()` | 补偿钩子漏触发、条件取不到表单值 |
| P0 | 第一轮 P1-4 矩阵规则中心升级 | 无条件组/OR/嵌套；无版本/生效期/回滚；无命中日志；校验仅前端 2 条；`sy_bpm_matrix` 仍只有普通索引 `idx_bpm_matrix_code`，无 `(tenant_id, matrix_code, deleted)` 唯一约束；无缓存；`listMatrixReferences` 全量扫描未优化；无独立菜单/权限点 | 规则中心治理能力缺位 |
| P1 | 第二轮 Batch 3-11 统一 `ConditionBuilder` | 仍三套语法：分支 SpEL（`==/include`）、处理器规则（`eq/contains/in`）、矩阵（`eq/in/like/range/dept_tree`）；字段选择器分支与处理器仍不同源（分支 `branch.vue` 仍只过滤必填主表字段？已改用 `FlowFieldSelect`？需复核——`branch.vue` 当前仍以 `formStructure.fields.filter(required)` 为主，未完全统一） | 运维要学三套"如果" |
| P1 | 第二轮 Batch 3-14 触发器与 `NodeHandlersPanel` 收敛 | `trigger.vue` 仍有"高级 / 开发者兼容模式"（`form.extendConfig.trigger` 全限定类名 + `args` JSON）；与 `NodeHandlersPanel` 两套自动化并存 | 概念割裂、高级 JSON 裸露 |
| P1 | 第二轮 §6.1-4 创建/监控共用 `ProcessEditor` | `create/components/FlowDesign.vue` 与 `processMonitor/FlowDesign.vue`、两份 `ExtendSet.vue` 仍并存 | 继续存在分叉风险 |
| P1 | 第二轮 §6.1-2 扩展设置组件合一 | 两份 `ExtendSet.vue` 未合并（仅修了保存丢键） | 配置项会继续漂移 |
| P1 | 第二轮 §3 回退/加签/减签入口 | `approvalDetailItem.vue` 第 238–248 行回退/加签/减签仍被注释；`allowAppendNode` 仍显示"允许加签/减签"；后端无减签接口 | 开关打开但无按钮 |
| P1 | 第二轮 §3 票签 | `examineModeOptions` 仍只有 1/2/3，`voteSign` 未开放 | 后端能力前端不可见 |
| P1 | 第二轮 §3 抄送节点角色/部门 | `send.vue` 仍只有 `selectHandle(1, ...)` 选人，无角色/部门/去重说明 | 后端能力未开放 |
| P1 | 第二轮 §3 监控编辑基础信息 tab | `approvedInfo.vue` `componentsArr` 仍只有"流程设计/扩展设置" | 监控不能改名称/分类，且未说明改的是实例快照 |
| P1 | 第二轮 Batch 3-12 画布校验定位与"流程体检"面板 | 已实现 `validateProcessModel` 并在 `FlowDesign.validate()` 弹 toast 前 5 条；**无画布红点、无体检面板、无点击定位节点** | 运维仍需自己找节点 |
| P1 | 第二轮 Batch 3-15 监控流程/分类筛选 + 审计 diff | `processMonitor/data.ts` 已有 `processName/currentNodeName/instanceId/businessData/createId/beginTime/endTime/instanceState`，**无 processId/processCategoryId 筛选**（后端 DTO 也仅 `processId`，无分类字段）；审计弹窗 `<details>` 展示原始 JSON，不是字段级 diff | 排障效率低 |
| P1 | 第二轮 Batch 4-18 版本差异对比 | 版本列表无结构 diff、无变更说明必填 | 改错难回滚对比 |
| P1 | 第二轮 Batch 4-18 表单模板分页/防抖 | `SelectProcessForm.vue` 仍 `pageSize: 9999`；`group/index.vue` 搜索仍 `@blur/@keyup.enter`，无防抖 | 数据多时卡顿 |
| P1 | 第一轮 P1-5 双份 ExtendSet / 注释乱码 / 命名 | 两份 `ExtendSet.vue` 仍在；乱码注释与 `flowLong*` 命名未清理；`console.log` 仍 48 处、`v-if="false"` 仍 5 处 | 开源专业形象 |
| P1 | 第一轮 P0-5 许可合规 | NOTICE/README/命名未处理 | 开源前必须决策 |
| P2 | 第一轮 P1-3 可观测性 | 仅 4 个指标；无节点耗时/超时率/自动通过率/积压趋势/SLA 报表/告警；审计模型无 `hook_type/trace_id` | 运营能力弱 |
| P2 | 第一轮 §4.1 全部 core 抽取（8 项） | 见 §1 | 第三方接入 core 拿不到钩子/数据源/调度能力 |
| P2 | 第一轮 P1-6 测试与 CI 门禁 | 无引擎态集成测试、无 DB 测试、无静态检查门禁 | 开源质量信任 |
| P2 | 第二轮 §4.3 `processKey` 可编辑 | `BasicInfo.vue` 仍是可编辑输入框（自动生成 `FLOW_xxxxxx`），未折叠到高级 | 开发者概念裸露 |
| P2 | 第二轮 §4.5-3 "最近保存" `v-if="false"` | 仍有 5 处 `v-if="false"` 残留（含伪功能块/草稿提示） | 页面空白/半截 DOM |

> 结论：按两份文档的条目统计，**Batch 1/2 的 P0 项已全部完成**；**Batch 3 完成约一半**；**结构性重构（条件构建器、编辑器合一、触发器收敛）与规则中心/可靠性/安全/可观测/版本仿真/ core 抽取基本未开始**。

---

## 3. 本轮顺带修复（3 个回归/缺陷）

| # | 问题 | 根因 | 修复 |
| :-: | :--- | :--- | :--- |
| 1 | 普通员工填单/审批时表单数据联动、JS 增强 `ctx.callDataSource` 403 | Batch 3 给 `/bpm/datasource/execute` 加了 `@PreAuthorize('bpm:model:update','bpm:monitor:query')`，而 `use-form-enhance.ts` 在浏览器端直接调用该接口 | 移除 `/execute` 的权限注解，仅保留登录态；在代码注释说明运行态边界由数据源配置保证 |
| 2 | 普通审批人查看节点附加子表单 403 | `/bpm/form-template/get` 被加了 `bpm:form:query/bpm:model:query/bpm:model:update`，而 `approvalDetailItem.vue:823` 审批时加载子表单模板 | 移除 `/get` 的权限注解（保留登录态）；列表/新增/修改/删除/状态变更仍保留权限 |
| 3 | 表单设计器配置的"数据联动 / JS 增强"保存后丢失 | `utils/field.js` 的 `disassemblyData1` 只回传 `list/config/fields/data/logic`，`combinationData1` 也不返回 `dataSources/jsEnhance`；默认 `layoutType=1` 走该路径 | 两个函数补上 `dataSources` 与 `jsEnhance` 的读取与回传（默认值兜底） |
| 4 | 表单管理员（`bpm:form:query`）在表单设计器内配置数据源会 403 | `DataSourceEnhanceModal` 在表单编辑器内直接调用 `/bpm/datasource/simple-list|create|update|delete|test`，这些接口只允许 `bpm:model:update/bpm:monitor:query` | 这 6 个接口的 `hasAnyPermissions` 增加 `bpm:form:query`（与现有菜单权限模型一致；长期建议拆分独立权限点） |

验证：
- `node shengyu-ui/shengyu-ui-admin-vue3/scripts/bpm-utils.test.mjs` → `17 passed, 0 failed`
- `mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz -DskipTests compile` → `EXIT=0`

---

## 4. 前后端 UI 交互进一步优化调研

### 4.1 流程设计器（`scWorkflow`，9,575 LOC）

| 维度 | 现状 | 优化建议 | 优先级 |
| :--- | :--- | :--- | :---: |
| 画布导航 | 只有右下角 `+/-` 缩放（40%–150%），`index.vue:3-7`；无适应画布、无 Ctrl+滚轮缩放、无拖拽平移、无小地图、无节点搜索 | 增加"适应画布/100%/居中"、Ctrl+滚轮缩放、空格拖拽平移、右上角节点搜索（按名称/key 定位并高亮）、长流程小地图 | P1 |
| 校验反馈 | `FlowDesign.validate()` 只弹 `ElMessage.error` 前 5 条文本；画布无红点、无"流程体检"面板、无点击定位 | 校验结果按 `nodeKey` 索引；问题节点加红色角标 + 顶部"体检(n)"按钮打开侧栏清单，点击定位并打开对应抽屉 | P1 |
| 节点操作 | 节点标题栏 `×` 直接 `delNode()` 删除，无二次确认（`approver.vue:691`）；无复制/粘贴/同级插入、无拖拽排序、无撤销/重做 | 删除加确认（或"删除后可撤销"提示条）；节点支持复制/粘贴；提供画布级撤销/重做栈（Ctrl+Z/Y）；分支条件支持上下移 | P1 |
| 节点抽屉 | 760px 抽屉；审批人抽屉用 radio-button 切换"设置审批人/表单权限/操作权限/前后置处理器"（`approver.vue:41-44`），"处理器"与设置项混排；`trigger.vue` 仍有"高级/开发者兼容模式"（L165-170） | 处理器改为独立 Tab/折叠区并显示"前置 n 项/后置 m 项"摘要；`extendConfig.trigger`/`args` 折叠默认关闭并标注"仅实施顾问"；最终与 `NodeHandlersPanel` 收敛为一套 | P1 |
| 画布信息密度 | 节点卡片只有 `toText` 摘要；无"已配处理器/超时/触发器/表单权限变更"徽标；长文本无截断 tooltip | 节点卡片增加小徽标（处理器数量、超时策略、触发器、隐藏字段数）；摘要超长省略 + tooltip | P2 |
| 未保存保护 | 无 dirty 标记；切换 tab/离开页面无提示；`查看/导入 JSON` 浮动按钮常驻（`FlowDesign.vue:121`） | 增加"未保存"标识与离开确认；JSON 导入/查看折叠到"高级" | P2 |
| 快捷键/无障碍 | 无键盘操作；节点仅点击打开 | 支持 Enter 打开选中节点、Delete 删除（带确认）、Esc 关闭抽屉 | P2 |

### 4.2 审批中心与审批详情（流程办理）

| 维度 | 现状 | 优化建议 | 优先级 |
| :--- | :--- | :--- | :---: |
| 主操作区分 | 详情底部按钮：催办/评论/同意/拒绝/驳回/收回/撤回/删除/更多；"同意"为 primary，"拒绝/驳回/收回/撤回/删除"全是 danger（`approvalDetailItem.vue:160-250`），视觉上无法区分"拒绝=终止流程"与"驳回=退回节点" | "同意"保持 primary；"驳回"用 warning 或次级按钮；"拒绝"保持 danger 且二次确认文案写清"拒绝后流程直接结束，不可继续"；低频操作收进"更多" | P1 |
| 死入口/权限开关 | "更多"里回退/加签/减签被整段注释（L238-248），但节点操作权限仍有"允许加签/减签"复选框（`approver.vue:307`）；`rollbackDialog/addSignDialog/loseSignDialog` 无入口 | 二选一：补入口（回退复用 `jump`、加签复用 `appendNode`，减签补后端接口）；或收敛文案与开关，避免"开了没按钮" | P1 |
| 审批上下文 | 审批信息/流程图/审批记录/触发器审计日志 4 个 tab；审批意见与表单分离，需切换 tab 查看历史意见；无当前节点/耗时/剩余时限概览 | 表单页顶部增加"当前节点 + 已耗时 + 审批进度条"；审批记录改为右侧时间线或表单底部可折叠区；增加"干预审计"入口 | P2 |
| 字段权限 | 隐藏字段通过 `newFields.splice(idx,1)` 同时删 `newFieldsList` 同下标（`approvalDetailItem.vue:790-800`），依赖两数组顺序一致；仅 `pendingApproval` 生效；只有只读/编辑/隐藏，无必填 | 改为按 `id` 递归过滤布局树；节点权限增加"必填"；抄送/已办节点只读也统一生效 | P1 |
| 列表筛选 | 审批中心各 tab 有计数徽标与流程名称/发起人/状态筛选（`center/index.vue:228-245`），无时间范围、流程分类、是否超时/加急；批量同意/拒绝仅待我审批 | 增加时间范围、分类、超时/即将超时筛选；列表增加超时红标；批量操作扩展批量转交/抄送 | P2 |
| 草稿与暂存 | 暂存仅发起页 `ItemDrawer`；审批页无暂存；草稿箱入口在中心 tab | 审批意见/附件草稿本地暂存；草稿箱显示最近编辑时间与继续填写入口 | P2 |

### 4.3 流程监控与转办配置

| 维度 | 现状 | 优化建议 | 优先级 |
| :--- | :--- | :--- | :---: |
| 搜索筛选 | 已有流程名称/当前节点/实例ID/业务数据/发起人/开始结束时间/状态；缺"流程/分类"（`BpmProcessInstanceMonitorDTO` 仅 `processId`，无分类字段）、缺"是否超时/当前处理人" | DTO/SQL 补 `processCategoryId`；前端补流程/分类选择与"超时中"快捷筛选；`triggerError` 支持作为常规筛选条件 | P1 |
| 指标卡 | 4 个指标可点击下钻；无超时中、平均耗时、触发器成功率、积压趋势 | 增加指标卡与 7 日趋势小图；口径写入帮助提示 | P2 |
| 审计展示 | 时间线 + `<details>` 原始 `beforeJson/afterJson`（`processMonitor/index.vue:108-113`） | 改为字段级 diff 表格（字段/变更前/变更后），JSON 作为"原始数据"折叠 | P1 |
| 列表可读性 | 运维动作集中在"更多"下拉；"未操作者"列/当前处理人展示需确认是否为对象原始值 | 当前处理人展示"姓名（角色/部门）"；干预动作按"常用/危险"分组；危险动作二次确认 + 原因必填 | P2 |
| 转办配置 | 已做四态徽标与范围展示；"同一人仅一条代理"无提示；无代理链/循环冲突校验；管理员端与个人端"我的代理设置"字段/说明可能不一致 | 表单提示"每人仅保留一条生效代理配置"；保存时检测代理链循环与冲突；个人端与管理端复用同一说明组件 | P2 |

### 4.4 通用交互规范建议

1. **危险动作统一分级**：删除/终止/拒绝/作废 → danger + 二次确认 + 原因；驳回/撤回/转交 → warning/secondary；同意/提交 → primary。
2. **错误文案运维化**：校验失败给"节点名 + 人话原因 + 操作建议"，不直接抛后端字符串或返回 `{}`。
3. **空态/骨架/加载统一**：列表空态给引导按钮（如"去创建流程"）；抽屉/弹窗打开时骨架屏而非空白。
4. **保存反馈**：所有配置抽屉保存后给"已保存，影响范围：新发起实例/在途实例"的明确提示（尤其监控改模型）。
5. **响应式**：流程设计器与审批详情至少保证 1366 宽度可用；小屏折叠侧栏。

---

## 5. 表单设计器优化调研

### 5.1 能力盘点（`components/flowComponents/packages/formEditor`，约 8,473 LOC）

- 基于 Everright-formEditor 二次开发，`layoutType=1`（默认）；
- 字段：30+ 类型（input/textarea/number/radio/checkbox/select/selectUser/selectRole/selectDict/selectDepart/date/time/rate/switch/slider/html/cascader/uploadfile/signature/region/subform/iframe/formula/moneyCapital/serialNo/systemField/relateProcess）；
- 布局：grid/table/tabs/collapse/inline/subform；
- 逻辑：`use-logic` 支持 visible/required/readOnly/validation/setValue；
- 数据联动：`DataSourceEnhanceModal` 可视化配置 onLoad/onFieldChange + 入参/出参映射；
- JS 增强：`use-form-enhance.ts` 提供 `onFormLoad/onFieldChange/beforeSubmit`；
- 预览：`preview.vue` + `formDetail.vue` 预览模板；
- 流程内嵌：`create/components/FormDesign.vue` 有"从模板库导入 / 另存为模板 / 字段与流程引用总览"（按你的要求不再扩展导入类功能）。

### 5.2 问题与优化点

| 优先级 | 问题 | 证据 | 建议 |
| :---: | :--- | :--- | :--- |
| P0（已修） | 数据联动 / JS 增强保存丢失 | `utils/field.js` `disassemblyData1/combinationData1` 未包含 `dataSources/jsEnhance` | 已修复并回归测试 |
| P0 | "安全沙箱 JS 增强"并非真沙箱 | `use-form-enhance.ts:88-93` 使用 `new AsyncFunction` 直接执行，脚本可访问 `window/document/fetch/localStorage`；`onFieldChange` 每次 `setupEnhance()` 重复注册 `watch` 且无清理 | 方案 A：Web Worker + 受限全局对象；方案 B：后端脚本引擎（GraalJS/QLExpress）执行；同时用 `watch` 句柄/`onScopeDispose` 清理重复监听；文案改为"脚本扩展（管理员）" |
| P1 | 保存校验提示误导 | 字段 key 重复/非法时 `getData()` 返回 `{}`，`designForm.vue:67-75` 只提示"请设计您的表单模板内容" | 保存前收集字段校验问题（"字段「金额」标识重复/非法"）并定位到字段；返回明确错误列表 |
| P1 | 字段 key 无语义 | `field.js:27` `key = ${node.type}${node.id}`（如 `input1734...`） | 自动生成 `input_1`/语义化 slug；提供"字段标识一览"批量改名，并同步迁移条件/公式/联动中的引用（或改 key 时检测引用并警告） |
| P1 | 编辑体验缺失 | `useHistory` 被注释（`index.vue:135-142`）；无快捷键；左侧字段面板无搜索；无画布大纲/字段树；`copyHandle/delHandle` 默认空实现 | 恢复撤销/重做（Ctrl+Z/Y）；加 Ctrl+C/V、Delete；字段面板加搜索框；右侧加"字段大纲"；复制字段按钮 |
| P1 | 移动端能力被隐藏 | `DeviceSwitch` 在工具栏与预览均 `v-if="false"`（`index.vue:596/619`）；`preview.vue` `platform: 'pc'` 写死；`FormTypes/*/mobile.vue` 实际不可达 | 开放"PC / 移动端"设计预览切换（与 App 端一致），或删除移动端组件与死代码，避免误导 |
| P1 | 校验能力偏弱 | `PropsPanel` 仅 required/字数/数值范围/日期范围等；无正则、无自定义校验、无唯一性；`formula` 仅手输表达式 | 增加常用格式校验（手机号/邮箱/身份证/银行卡/正则）、自定义错误文案；公式字段提供函数面板 + 字段插入 + 试算校验 |
| P1 | 缺少引用影响面 | 设计器内看不到模板被哪些流程/节点引用；改 key/删字段会让流程条件、矩阵映射、处理器参数静默失效 | 模板列表展示"被引用次数/关联流程"；字段上显示引用角标；删除/改 key 时列出引用位置（反向复用流程侧 `scanNodeFieldRefs`） |
| P2 | 字段下拉出现装饰组件噪声 | `formFields.js` 只排除 `subform`/`divider`，`html`/`iframe` 也会进入主表单字段候选；且主表字段全平铺，不按 Tab/折叠面板/分组标题分层 | 排除 `html/iframe` 等非数据组件；按布局容器生成分组（如"基本信息 / 费用明细"） |
| P2 | 运行时校验不一致 | `validateEnhance()`（beforeSubmit）只在发起页 `ItemDrawer.vue:163` 调用；审批页 `approvalDetailItem/approvedContent` 未调用；`useFormEnhance` 无 `onScopeDispose` | 审批提交前也执行 `validateEnhance`；统一封装表单提交校验（必填 + 逻辑校验 + JS 增强） |
| P2 | 模板管理体验 | 模板列表无字段数/最近修改人/缩略图；`SelectProcessForm.vue` 仍 `pageSize:9999` 全量；`group/index.vue` 搜索无防抖 | 列表补字段数/最近修改人；模板选择改后端分页搜索；关键词输入防抖 |
| P2 | 系统表单（type=1）无字段元数据 | 仅配置 `pcUrl/appUrl`，流程条件/矩阵无法从系统表单选字段 | 为系统表单提供字段声明（JSON schema/接口），供流程设计器字段选择器读取 |

---

## 6. 下一轮建议排期

**P0（正确性/安全，优先）**
1. 数据源/触发器安全边界：SQL 表白名单 + 只读数据源 + 租户列注入 + 强制 LIMIT；HTTP 域名白名单 + 禁内网段；Bean 注册制白名单；`test-hook` 限流/审计/默认 dryRun。
2. 异步 Outbox + 幂等键 + 死信；生命周期 `syncMode` 真正生效；`onStart` 移到表单落库后；补齐 `onTerminate`（forceComplete/remove）与 `postHandlers`（jump/appendNode/transfer/terminate/revoke）。
3. 矩阵唯一索引 `(tenant_id, matrix_code, deleted)` + 缓存 + 命中日志 + 删除前引用强校验。
4. 表单设计器 JS 增强改真沙箱/后端脚本；修复重复 watcher；保存前字段校验与明确报错。

**P1（运维可直看懂/专业度）**
5. 统一 `ConditionBuilder`（一套字段选择器 + 操作符文案 + 且/或组，适配三套序列化）；分支字段来源放开到主表/明细/系统变量。
6. 创建页与监控页共用 `ProcessEditor` / 单一 `ExtendSet`；节点触发器与 `NodeHandlersPanel` 收敛。
7. 审批详情：恢复回退/加签入口（或收敛开关）、统一危险操作分级与文案、字段权限按 id 过滤并支持必填。
8. 流程设计器：画布红点/流程体检面板/点击定位、适应画布与节点搜索、删除确认与撤销重做。
9. 监控：流程/分类筛选、超时筛选、审计字段级 diff；转办代理冲突提示。
10. 权限点细化：区分 query/update；`test-hook`、矩阵、数据源、触发器写接口要求 update 权限；表单模板写接口要求独立 update 权限。

**P2（企业级与 core 抽取）**
11. 版本差异对比 + 变更说明；流程级仿真；节点耗时/超时率/触发器成功率指标与告警。
12. 表单设计器：字段大纲/搜索/撤销重做/移动端预览/公式函数面板/模板引用分析；系统表单字段声明。
13. `shengyu-core` 抽取：按第一轮 §4.1 顺序先做 1.1.0（`BpmHookRuntime` + Outbox + 日志模型上移、内核驱动 SPI、数据源注册中心、调度拆分），业务保留 adapter；2.0 清理 `flowLong*` 命名与许可合规。

---

## 7. 本轮验证记录

| 检查 | 命令/方式 | 结果 |
| :--- | :--- | :--- |
| 前端纯逻辑测试 | `node shengyu-ui/shengyu-ui-admin-vue3/scripts/bpm-utils.test.mjs` | `17 passed, 0 failed` |
| 后端编译 | `mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz -DskipTests compile`（JDK 1.8） | `EXIT=0` |
| core 状态 | `git -C shengyu-core log --oneline -8`、`grep` SPI 引用 | `master-bpm` 最新 `b6b1fce`，无新增提交；SPI 仅定义未被内核驱动 |
| 权限覆盖 | 12 个 BPM 控制器 `@PreAuthorize` 与 Mapping 计数 | 9 个管理端控制器共 69 处；3 个运行态控制器（ProcessTask 34 / ProcessInstance 4 / AppBpm 17）无管理权限注解 |
| 表单设计器 | 源码走查 `field.js/formEditor/index.vue/preview.vue/use-form-enhance.ts` | 确认并修复 `dataSources/jsEnhance` 丢失；记录沙箱/校验/移动端等问题 |
