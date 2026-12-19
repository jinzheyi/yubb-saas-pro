# 圣钰 SaaS BPM 工作流平台全局设计文档索引与架构总览

> **使用说明（面向研发与 AI 助手）**：本目录存放对标 **泛微（Weaver e-cology）** 的 BPM 全链路调研与全局设计文档。为避免多模块设计断档或重复造轮子，**实施任何模块前请先阅读本总览的「跨模块共享契约」与「文档依赖矩阵」**，再精读对应专题文档。

---

## 一、文档目录与职责边界（无重叠原则）

| 文档 | 核心负责范围 | 关键关联文档 |
| :--- | :--- | :--- |
| **[form-and-model-global-design.md](./form-and-model-global-design.md)** | **表单管理**（分类树、模板预览/克隆/绑定溯源/版本）与 **流程模型列表治理**（分组排序修复、模型卡片信息重构、导入导出） | 创建入口细节见 `process-creation-entry-global-design.md`；上传修复见 `form-designer-global-design.md` |
| **[process-creation-entry-global-design.md](./process-creation-entry-global-design.md)** | **流程创建入口与建模向导闭环**：三类流程（`main` 自主审批 / `business` 业务关联 / `child` 公共子流程）的场景引导弹窗、统一 `create/index.vue` 动态步骤与后端校验隔离 | 上游列表见 `form-and-model-global-design.md`；`child` 挂载见 `subprocess-global-design.md` |
| **[form-designer-global-design.md](./form-designer-global-design.md)** | **表单设计器（`formEditor`）**：字典中文下拉修复、上传环境变量与鉴权统一、公式计算/金额大写/流水号/明细表增强等企业组件扩展 | 节点挂载与权限见 `subform-global-design.md`；发起渲染见 `launch-center-global-design.md` |
| **[engine-design-completion-audit-2026-12-18.md](./engine-design-completion-audit-2026-12-18.md)** | **设计落地核查报告**：发起页/详情页统一目标完成度、工作日历 core 默认+业务扩展、节点子表单缺口修复与后续优化点 | 核查各专题文档落地情况 |
| **[subform-global-design.md](./subform-global-design.md)** | **审批节点附加子表单（`actionUrl`）**：审批办理时渲染、校验、落库快照、审批记录回溯与字段回写流程变量 | 表单引擎能力依赖 `form-designer-global-design.md` |
| **[subprocess-global-design.md](./subprocess-global-design.md)** | **子流程节点（`callProcess`）**：预览路由修复、主子字段入参/回写映射、父子实例穿透查看、生命周期联动与多实例裂变 | 子流程创建入口依赖 `process-creation-entry-global-design.md` |
| **[delay-and-route-global-design.md](./delay-and-route-global-design.md)** | **延迟等待（`timer`）与路由分支（`routeBranch`）**：到期定时唤醒闭环、防死循环熔断、拓扑过滤与统一条件构造器 | 与 `trigger-global-design.md` 共用 `BpmTimerTaskJob` 定时调度器 |
| **[trigger-global-design.md](./trigger-global-design.md)** | **触发器（`trigger`）**：`NodeModel` 空类名修复、去锁死锁与多租户上下文透传、动作注册中心、日志表 `sy_bpm_trigger_log` 与失败重试 | 与 `delay-and-route-global-design.md` 共用 `BpmTimerTaskJob` 定时调度器 |
| **[launch-center-global-design.md](./launch-center-global-design.md)** | **发起申请门户与全局发起入口**：个人工作台概览、草稿箱、常用收藏、跨页面无感 `+ 发起申请` 入口与双栏填报抽屉 | 仅展示 `main` 流程，依赖 `process-creation-entry-global-design.md` 的类型隔离 |
| **[monitor-and-transfer-global-design.md](./monitor-and-transfer-global-design.md)** | **流程监控与转办（审批代理）配置**：运维全生命周期干预、监控转交 Bug 修复、个人自助代理、范围过滤与防环路校验 | 监控详情穿透依赖 `process-detail-global-design.md` |
| **[process-detail-global-design.md](./process-detail-global-design.md)** | **流程详情页总集成规范**：合并重复详情组件、状态×角色权限矩阵、节点子表单/子流程穿透/延迟与触发器状态汇聚展示 | **运行态总枢纽**，集成 `subform`、`subprocess`、`delay-and-route`、`trigger`、`form-designer`、`monitor` |
| **[business-linked-process-global-design.md](./business-linked-process-global-design.md)** | **企业级复杂流程扩展架构**：动态数据源中心（DataSource Hub）、表单双轨引擎（可视化逻辑 + JS 增强沙箱）、节点前后置处理器、自定义代码设计器与高级节点矩阵 | 扩展 `trigger-global-design.md` 与 `form-designer-global-design.md` |
| **[enterprise-bpm-advanced-capabilities.md](./enterprise-bpm-advanced-capabilities.md)** | **对标大厂高阶能力与防重衔接设计**：明确与现有 `processMonitor`、`transferConfigure`、`center` 的收口边界；补充审批矩阵、SLA 工作日历、`callAi`、打印 PDF、批量审批、IM 卡片与 OpenAPI 详细方案 | 强衔接 `monitor-and-transfer-global-design.md` 与 `process-detail-global-design.md` |
| **[engine-enterprise-refactor-master-plan-2026-12-18.md](./engine-enterprise-refactor-master-plan-2026-12-18.md)** | **企业级重构总清单（68 项 / W4~W11）**：WS-1~WS-8 全量事项、验收标准、波次进度与状态 | 落地报告见 `engine-w11-enhancement-report-2026-12-18.md` |
| **[core-1.1.0-bpm-contract.md](./core-1.1.0-bpm-contract.md)** | **core 1.1.0 BPM 契约**：`BpmProcessSetting` 字段、业务适配清单、工作日历 SPI、表达式安全、AI 审单 SPI | 对应 `shengyu-core` 独立仓库 |
| **[engine-manual-test-fix-report-2026-12-18.md](./engine-manual-test-fix-report-2026-12-18.md)** | **人工测试前修复报告**：菜单 mojibake 修复、业务数据清理、全流程覆盖自测 34/0（触发器/callAi/多子表单/条件/并行/包容/子流程/抄送/延迟/套打/OpenAPI）、3 个真实缺陷修复（列表查询 500、async 触发器悬挂）、UI 飘移位移去除 | 环境与测试资产清单见文内 |
| **[engine-w5-w10-wave-report-2026-12-18.md](./engine-w5-w10-wave-report-2026-12-18.md)** | W5~W10 波次落地报告 | 前置依赖 `engine-enterprise-refactor-master-plan-2026-12-18.md` |
| **[engine-w12-advanced-report-2026-12-18.md](./engine-w12-advanced-report-2026-12-18.md)** | **W12 高阶能力落地**：子表单多挂载调研结论与防乱三原则（数据域隔离/回写冲突阻断/分区渲染）、子表单字段级权限、延迟节点提前放行、套打模板（打印/另存 PDF）、OpenAPI（HMAC 签名鉴权与应用管理）、callAi 自动预审节点（core `DefaultBpmFlowAiHandler` + 设计器配置 + 详情 AI 横幅） | W11 报告、`core-1.1.0-bpm-contract.md` W12 补充契约 |\n| **[engine-w11-enhancement-report-2026-12-18.md](./engine-w11-enhancement-report-2026-12-18.md)** | **W11 优化轮落地报告**：SEC-07/08、FORM 遗留收口、发起标题/紧急度、详情横幅与倒计时、收藏后端化、AI 审单 core 封装 + 业务独立配置入口、工作日历手动批量维护、命名清理与门禁结果 | 承接 `engine-design-completion-audit-2026-12-18.md` 第四节 |
| **[core-engine-extension-guide-2026-12-19.md](./core-engine-extension-guide-2026-12-19.md)** | **core 扩展能力与第三方接入指南**：待办通知 SPI（BpmNotifySender）、表单人员字段审批人(NodeSetType.formField)、数据源执行引擎下沉、forceArchive 强制归档、流程分组管理员、@BpmAction 参数声明与升级注意事项 | W14/W15 落地产物；core 已本地 install 未推送 |
| **[engine-vendor-benchmark-and-code-field-ux-research-2026-12-19.md](./engine-vendor-benchmark-and-code-field-ux-research-2026-12-19.md)** | **泛微对标复查 + core 边界 + 英文编码字段易用性调研**：能力对比与"该补/不追"清单、core 下沉建议、9 个新发现缺陷、27 处编码字段清单与改造交互、W13~W15 排期 | 只读调研；落地时配合 `engine-enterprise-refactor-master-plan-2026-12-18.md` |
| **[engine-e2e-smoke-checklist-2026-12-18.md](./engine-e2e-smoke-checklist-2026-12-18.md)** | 端到端冒烟清单（需数据库/Redis 环境执行） | 与 CI 门禁 `scripts/ci-bpm-gate.sh` 配合 |

---

## 二、全链路业务闭环总图

```mermaid
flowchart LR
    M1["1. 表单管理 & 表单设计器<br/>form-and-model + form-designer"] --> M2["2. 流程创建向导<br/>process-creation-entry<br/>(main / business / child)"]
    M2 --> M3["3. 流程节点设计<br/>subform / subprocess<br/>delay-and-route / trigger"]
    M3 --> M4["4. 发起申请与全局入口<br/>launch-center (仅暴露 main)"]
    M4 --> M5["5. 运行态引擎与调度<br/>FlowLong + BpmTimerTaskJob<br/>+ FlowTaskTrigger"]
    M5 --> M6["6. 流程详情总枢纽 & 运维代理<br/>process-detail + monitor-and-transfer"]
```

---

## 三、跨模块共享技术契约（防断档强制约定）

1. **环境变量与文件上传统一约定**：
   - 前端 `.env.front` 使用 `VITE_BASE_URL` 与 `VITE_API_URL`（**禁止再使用未定义的 `VITE_APP_BASE_API`**）。
   - `form-designer`（`Uploadfile`、`designForm.vue`、`formDetail.vue`）与 `launch-center`（`ItemDrawer.vue`）**必须共用统一的 `getUploadUrl()` 与 `getUploadHeaders()` 工具函数**（携带 `Authorization: Bearer ...` 与 `tenant-id`，兼容 `{ code: 0, data: url }` 响应）。
2. **三类流程类型（`ProcessType`）唯一事实标准**：
   - `main`（自主审批流程）：4 步（基础信息 -> 在线表单设计 -> 流程设计 -> 扩展设置），发布后进入 `/bpm/process/list-launch` 供员工发起。
   - `business`（业务关联流程）：3 步（基础信息[必选业务表单 `formId`] -> 流程设计 -> 扩展设置），不进入通用发起门户，由业务系统按 `processKey` 触发。
   - `child`（公共子流程）：2~3 步（基础信息 -> 表单设计[可选] -> 流程设计），不进入发起门户，仅进入 `/bpm/process/list-child-top10` 供主流程「子流程节点」挂载。
3. **统一定时调度器（`BpmTimerTaskJob`）**：
   - **延迟等待（`PerformType.timer`）** 与 **延迟触发器（`PerformType.trigger`）** 共用同一个分布式调度任务 `BpmTimerTaskJob` 扫描 `sy_bpm_task.expire_time <= NOW()`，按租户恢复 `TenantContextHolder` 并使用 Redisson 分布式锁推进，**严禁实现两套重复扫表 Job**。
4. **`NodeModel.extendConfig` 扩展键名约定**：
   - `formConfig`：主表单字段权限数组（含可编辑/只读/隐藏/脱敏）
   - `subFormConfig`：节点附加子表单配置（配合 `NodeModel.actionUrl`）
   - `subProcessConfig`：子流程入参/回写映射与联动策略（配合 `NodeModel.callProcess`）
   - `triggerConfig`：动作编码、执行模式（同步/异步）、HTTP/Bean/参数映射、失败策略（兼容旧 `trigger` / `args`）
   - `preHandlers` / `postHandlers`：节点前置与后置处理器数组
   - `matrixConfig`：审批矩阵匹配规则（配合 `NodeSetType.MATRIX = 9`）
   - 全局 `processSetting.lifecycleHooks`：`beforeSubmit` / `onStart` / `onApproveEnd` / `onTerminate`
5. **流程节点字段选择与映射统一规范（`FlowFieldSelect` + `extractFormFieldGroups`）**：
   - 所有条件判断（`branch.vue`、`mergeBranch.vue`、`routeBranch.vue`）与数据映射（`approver.vue` 子表单回写、`subProcess.vue` 主子双向映射、`trigger.vue` 入参映射）**必须统一使用 `FlowFieldSelect.vue` + `utils/formFields.js`**。
   - 默认分组提取「主表单字段（含栅格/表格/标签页嵌套字段）」「明细表容器与明细表列（`subKey.colKey`）」「系统内置变量（`instanceId`/`startUserId`/`startUserName`）」，同时通过 `filterable + allow-create` 支持运维自定义输入扩展变量。

---

## 四、全局分阶段实施优先级总表

| 阶段 | 目标 | 涵盖改造项（按依赖顺序） |
| :--- | :--- | :--- |
| **Phase 1（P0 止血与全链路闭环）** | 消除崩溃 Bug、修通所有断链 | 1. 统一上传工具函数与修复字典中文下拉（`form-designer`）；<br/>2. 统一 `create/index.vue` 支持 `main/business/child` + 引导弹窗（`process-creation-entry`）+ 修复分组排序落库（`form-and-model`）；<br/>3. 修复 `NodeModel.executeTrigger` 空类名、`FlowTaskTrigger` 死锁与租户上下文、落地 `BpmTimerTaskJob`（`delay-and-route` + `trigger`）；<br/>4. 打通节点子表单运行态渲染提交（`subform`）与子流程预览路由/父子穿透查看（`subprocess`）；<br/>5. 升级 `launch/index.vue` 门户与草稿箱入口（`launch-center`）。 |
| **Phase 2（P1 企业级数据互通与易用性）** | 对标泛微核心能力 | 1. 公式计算/金额大写/流水号/系统字段组件（`form-designer`）与子表单字段回写分支变量（`subform`）；<br/>2. 主子流程字段入参/回写映射与生命周期联动（`subprocess`）；<br/>3. 触发器动作注册中心与可视化映射（`trigger`）、路由防死循环与公共条件编辑器（`delay-and-route`）；<br/>4. 全局 `+ 发起申请` 弹窗入口与表单/流程克隆导出（`launch-center` + `form-and-model`）。 |
| **Phase 3（P2 集团级高阶扩展）** | 复杂组织协同（已完成） | 1. 多实例子流程（按明细表/人员裂变，`subprocess`）；<br/>2. 明细表增强（列汇总/Excel/列级权限）与关联审批单（`form-designer`）；<br/>3. 触发器审计台账 `sy_bpm_trigger_log` 与补偿重试（`trigger`）。 |
| **Phase 4（业务联动与双轨引擎）** | 解决复杂业务强联动 | 1. `sy_bpm_datasource` 动态数据源中心（`business-linked-process`）；<br/>2. `formEditor` 补齐 `generateFilterdata.js` 全组件、放开 `validation` 校验、新增 `setValue`/数据源联动与 `JS 增强沙箱`；<br/>3. `ExtendSet.vue` 全局生命周期钩子（`BeforeSubmit`/`OnStart`/`OnApproveEnd`/`OnTerminate`）与节点前后置处理器。 |
| **Phase 5（监控代理闭环与企业套件）** | 治理与效率跃迁 | 1. 修复并升级 `processMonitor`（顶栏 SLA 指标条 + 详情穿透 + 运维 Diff 审计 `sy_bpm_audit_log`）与 `transferConfigure`（个人自助代理 + 范围/防环校验）；<br/>2. 多维审批矩阵（`NodeSetType.MATRIX`）+ 租户工作日历与 SLA 超时升级；<br/>3. 「待我审批」批量审批 + 可视化套打模板与 PDF 导出。 |
| **Phase 6（开放协同与 AI 赋能）** | 生态集成与智能化 | 1. 前端开放 `inclusiveBranch` 包容分支 + `Callback` 外部等待节点 + 在线 Groovy/Aviator 脚本试跑；<br/>2. IM 消息卡片微审批 + OpenAPI 网关（HMAC 验签）+ 幂等防重；<br/>3. 激活 `NodeModel.callAi`：AI 审单助手与 AI 自动预审节点。 |

---

## 五、开源架构边界：`shengyu-core` 与 `yubb-saas-pro` 职责划分建议

为保持 `yubb-saas-pro` 开源清晰度并沉淀通用引擎能力至 `shengyu-core`（`shengyu-spring-boot-starter-bpm`）：
1. **可下沉抽取至 `shengyu-core` 的通用引擎能力（无业务/租户耦合）**：
   - `NodeSetType.matrix(9, "审批矩阵")` 枚举常量；
   - `BpmNodeHandler` / `BpmLifecycleHook` / `TaskTimeoutEscalator` 等纯 Java SPI 接口与通用执行调度抽象；
   - `BpmAction` 触发器动作 SPI 与内置 `HttpWebhookTriggerAction`、`BpmAuditLog` 通用审计实体基类。
2. **保留在 `yubb-saas-pro`（`shengyu-module-bpm-biz`）的业务/租户实现**：
   - 依赖 `system-api`（`AdminUserApi`、`DeptApi`、`NotifyMessageSendApi`）与多租户表 `sy_bpm_*` 的 `FlowTaskActorProvider`、`BpmMatrixServiceImpl`、`BpmDataSourceServiceImpl`、`BpmProcessMonitorServiceImpl`、`BpmTransferConfigureServiceImpl` 与 `BpmProcessTaskServiceImpl`。
