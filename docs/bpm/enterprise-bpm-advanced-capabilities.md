# 圣钰 BPM 流程引擎：对标大厂企业级高阶能力全景调研、防重衔接与详细设计

> **调研目标**：在已完成「基础审批流、子表单、子流程、分支路由、触发器、流程办理中心、流程监控与转办配置」的基础上，本文对标 **泛微 e-cology 10、飞书审批、钉钉宜搭 Pro、金蝶云苍穹、Camunda Enterprise**，深挖 `shengyu-core`（如 `NodeModel` 预留的 `callAi`、`termAuto`、`allowWorkMode`、`passWeight`、`remind`、`groupStrategy`）潜力，并**逐项与现有「流程监控」「转办配置」「流程办理」做防重复交叉核查与无缝衔接设计**，确保每一项高阶能力都实用、不冗余、可落地。

---

## 一、现有模块防重复核查与无缝衔接矩阵（关键约束）

为避免出现“多个相似菜单”或“两套配置互相冲突”，所有新增企业级能力必须严格遵守以下**收口与衔接边界**：

| 高阶能力 | 拟新建（❌ 禁止重复） | 现有模块收口与衔接方案（✅ 唯一落点） |
| :--- | :--- | :--- |
| **SLA 超时监控 & 在途热干预 & 效率分析** | 禁止新建独立的「流程干预台」或「BPM 统计报表菜单」 | **收口至现有「流程监控（`processMonitor`）」**：<br/>1. 监控页顶部嵌入轻量「SLA 与效能健康条（运行中 / 已超时 / 触发器异常 / 节点平均耗时 Top5）」，点击指标直接过滤下方列表，做到「发现异常 → 立即干预」一屏闭环；<br/>2. 复用现有 `ProcessEditorModal` 升级为「表单 Diff 审计修改 + 运行态节点加减签」，每次运维干预强制填写原因并写入 `sy_bpm_audit_log`；<br/>3. 列表点击「详情」穿透至 `process-detail`（`isMonitor=true`），集成延迟放行与 `sy_bpm_trigger_log` 重试。 |
| **超时自动转办 & 个人自助代理** | 禁止在节点内另建「独立超时代理人表」，禁止新增「个人代理菜单」 | **衔接现有「转办配置（`transferConfigure`）」**：<br/>1. **SLA 超时自动转办联动**：节点超时策略为「自动转办」时，优先读取 `sy_bpm_transfer_configure` 中该审批人已生效的代理规则；未配置时再走节点指定的兜底人或上级主管；<br/>2. **个人自助入口**：在「流程办理（`/bpm/center`）」右上角增加「代理设置」抽屉，直接复用后端 `TransferConfigureController` 已预留的 `/my` 与 `/save` 接口；<br/>3. **职责隔离**：「审批矩阵」负责**事前按业务维度算人**，「转办配置」负责**事中/超时委托代理**（审批记录保留 `{代理人}（代 {原审批人} 审批）`）。 |
| **批量审批** | 禁止新增单独的「批量审批页面」 | **嵌入「流程办理（`/bpm/center`）-> 待我审批」**：受 `ExtendSet.vue` L54 预留开关控制，表格支持多选一键同意/驳回；若单据当前节点挂载了**必填附加子表单（`actionUrl`）**，自动跳过并提示「需进入详情填写子表单」。 |
| **AI 审单助手 / 人工催办 / 套打 PDF** | 禁止分散为外部独立页面 | **全部收拢至「流程详情页（`ApprovalDetailItem.vue`）」**：头部操作区提供「催办（1h 冷却）」「打印 / 导出 PDF」；右侧提供可折叠「AI 审单助手」抽屉。 |

---

## 二、大厂企业级高阶能力全景对标

| 能力域 | 大厂标杆实践（泛微 / 飞书 / 金蝶） | 我方现有底座盘点 | 扩展落地方向 |
| :--- | :--- | :--- | :--- |
| **1. 多维审批矩阵** | 二维/多维决策表动态定人（`公司×部门×金额`） | 仅固定角色/部门/自选（`NodeSetType` 1~8） | 新增 `NodeSetType.MATRIX(9)` + 矩阵配置表 |
| **2. SLA 与工作日历** | 工作日历计时、临近催办、超时升级主管/转办 | `NodeModel` 已有 `allowWorkMode`/`termAuto`/`workDay`/`remind` | 租户工作日历 + 预警/升级 + 联动 `transferConfigure` |
| **3. AI 智能审批引擎** | AI 合同风控预审、发票查重、AI 自动审批节点 | `NodeModel.java` L77 **已预留 `callAi` 字段** | AI 审单助手 + `callAi` 自动预审节点 |
| **4. 效能诊断与监控** | 节点耗时瓶颈、驳回率热力图、异常重放 | `processMonitor` 已有列表，缺统计条与详情穿透 | 监控顶栏嵌入 SLA/效能指标条 + 一键异常过滤 |
| **5. 打印模板与归档** | A4 套打（明细循环、手写签名、防伪二维码 PDF） | 已有 `signature` 签名控件，缺套打模板 | 可视化套打模板 + 防伪水印 PDF 导出 |
| **6. 批量与热干预** | 待办批量同意、在途调图/改数留痕 | `ExtendSet.vue` 隐藏批量开关，`ProcessEditorModal` 有雏形 | 开放批量审批 + 强制干预原因 Diff 审计 |
| **7. IM 卡片微审批** | IM 内嵌交互卡片，聊天窗口一键同意/驳回 | 已有 IM 模块与 Netty WebSocket 底座 | 推送结构化审批卡片 + 快捷审批回调 |
| **8. 幂等合规与开放** | 审批防重幂等、敏感查看留痕、OpenAPI 验签 | 已有 `sy_bpm_trigger_log`，缺幂等锁与开放网关 | `Idempotency-Key` + HMAC-SHA256 OpenAPI |

---

## 三、核心高阶能力详细设计（含表结构、接口契约与实用性边界）

### 3.1 多维审批矩阵（Approval Matrix）
* **数据模型**：
  - `sy_bpm_matrix`：`id`, `tenant_id`, `matrix_code`（唯一编码）, `matrix_name`, `dimensions_json`（输入维度定义，如 `deptId`, `expenseType`, `amount` 区间）, `outputs_json`（输出审批人列定义，如 `financeOwner`, `vpOwner`）。
  - `sy_bpm_matrix_row`：`id`, `matrix_id`, `condition_json`（维度匹配条件，支持精确/层级包含/数值区间）, `actors_json`（对应审批人 ID 集合）, `priority`（优先级）。
* **引擎对接**：`NodeModel.setType = 9`，`extendConfig.matrixConfig` 配置 `{ matrixCode, inputMapping, outputKey, fallbackUserIds }`。`FlowTaskActorProvider` 运行时按优先级匹配第一条命中行；若均未命中，自动降级至 `fallbackUserIds` 并记录告警日志，避免流程卡死。

### 3.2 SLA 时效治理、工作日历与超时升级（激活 `NodeModel` 预留字段）
* **数据模型**：`sy_bpm_work_calendar`（`tenant_id`, `work_days` 如 `1,2,3,4,5`, `work_periods` 如 `09:00-12:00,13:30-18:00`, `holidays_json` 节假日, `workdays_extra_json` 调休补班日）。
* **实用性计算规则**：
  - 当 `NodeModel.allowWorkMode = true` 时，任务创建时调用 `WorkCalendarService.calcExpireTime(startTime, workDay, workTime)` 跳过非工作时段计算真实 `expire_time`。
  - **分级动作**：
    1. **临近预警**：`expire_time - remindBeforeHours` 触发 `BpmTimerTaskJob` 发送提醒；
    2. **超时升级（`termMode` 扩展）**：`0-自动通过`、`1-自动拒绝`、**`2-自动升级上级主管`**（读取发起人/原审批人的连续主管）、**`3-自动转办`**（优先查 `transferConfigure` 有效代理，其次节点兜底人）。
  - **人工催办**：`POST /bpm/process-task/urge`（Redis 键 `bpm:urge:{taskId}:{userId}` 控制 60 分钟冷却，防恶意刷屏）。

### 3.3 AI 智能审批与辅助决策（激活 `NodeModel.callAi`）
* **审单助手（非侵入，实用优先）**：详情页调用 `POST /bpm/ai/review-summary`（传入脱敏后的表单 JSON + 审批历史），大模型输出结构化 JSON：`{ summary, riskLevel, riskPoints[], suggestedAction, suggestedComment }`，仅作决策参考，不替代最终人工拍板。
* **AI 自动预审节点（`NodeModel.callAi`）**：适用于发票核验、请假/报销合规初筛等标准化场景。节点配置 `{ agentId, confidenceThreshold, onPassAction: 'auto_complete', onRiskAction: 'to_human', fallbackAssignee }`，低置信度或高风险时自动转人工复核，确保安全可控。

### 3.4 自定义打印模板与防伪 PDF 归档
* **数据模型**：`sy_bpm_print_template`（`id`, `tenant_id`, `process_id`, `template_name`, `html_content`, `page_size` 如 `A4`, `orientation`, `watermark_enabled`）。
* **模板语法与实用性**：提供表单字段快速插入面板（`{{form.fieldKey}}`）、明细表循环语法（`{{#each form.subformKey}}...{{/each}}`）、节点签批与手写签名占位符（`{{node.nodeKey.comment}}`、`{{node.nodeKey.signatureImg}}`），以及底部自动生成的「实例验真二维码（扫码校验单据真伪与状态）」。

### 3.5 在途热干预与全链路审计日志（`sy_bpm_audit_log`）
* **数据模型**：`sy_bpm_audit_log`（`id`, `tenant_id`, `instance_id`, `task_id`, `operator_id`, `action_type` 如 `MONITOR_EDIT_FORM` / `MONITOR_JUMP` / `BATCH_APPROVE` / `VIEW_MASKED_FIELD`, `reason`, `before_json`, `after_json`, `create_time`）。
* **幂等防重契约**：所有提交/审批写接口支持请求头 `X-Idempotency-Key`（Redis `SETNX` 锁 30 秒），彻底杜绝弱网连点造成的重复扣减或双发任务。

### 3.6 开放平台（OpenAPI）与 IM 卡片微审批
* **OpenAPI 网关**：`/openapi/bpm/v1/**` 提供 `start`、`approve`、`reject`、`instance/{id}`、`callback/resume` 5 个核心接口，强制 `X-App-Key` + `X-Timestamp`（5 分钟防重放）+ `X-Signature`（HMAC-SHA256）验签。
* **IM 卡片微审批**：`FlowTaskListener` 在任务创建后向企业 IM 推送 `BPM_APPROVAL_CARD` 消息（含 3~5 个摘要字段 + 「同意」「拒绝」「查看详情」按钮），点击「同意/拒绝」直接调用带幂等校验的快捷审批接口并实时刷新卡片状态为「已同意/已拒绝」。

---

## 四、反过度设计原则与最终实施路线

1. **反过度设计守则**：
   - 80% 常规流程只用可视化逻辑 + 数据源即可，JS/Groovy 脚本作为「逃生舱」默认折叠，不增加普通管理员的心智负担；
   - 监控、代理、批量、打印、AI 全部融入现有 5 个工作流主菜单与详情页，**不新增冗余平行菜单**。
2. **分阶段落地顺序**：
   - **第一阶段（补齐联动闭环 & 消除现有模块断点）**：`sy_bpm_datasource` 数据源中心 + `LogicComponent` 放开校验/补全组件 + `ExtendSet` 全局生命周期钩子 + 修复 `processMonitor` 监控台与 `transferConfigure` 个人代理入口；
   - **第二阶段（企业级效率跃迁）**：多维审批矩阵 + SLA 工作日历与超时升级 + 批量审批 + 打印模板 PDF 导出；
   - **第三阶段（协同、安全与智能化）**：IM 卡片微审批 + OpenAPI 网关 + `sy_bpm_audit_log` + 激活 `NodeModel.callAi` 智能审批。

---

## 五、全链路闭环验收清单（防断档与防华而不实）

- [ ] **审批矩阵闭环**：矩阵 CRUD + `FlowTaskActorProvider` 命中解析 + 未命中兜底告警 + `ItemDrawer` 预览准确展示算人结果。
- [ ] **SLA 工作日历与超时升级闭环**：`WorkCalendarService` 正确跳过非工作时段 -> `BpmTimerTaskJob` 到期触发 `remind` 或 `termMode`（自动通过/拒绝/升级主管/优先查 `transferConfigure` 自动转办）-> 详情页催办受 60 分钟冷却限制。
- [ ] **流程监控与转办配置衔接闭环**：`processMonitor` 顶栏指标点击联动过滤；修复 `onDeliverTo` 传参 Bug；`ProcessEditorModal` 修改留痕写入 `sy_bpm_audit_log`；「流程办理」右上角个人代理抽屉调用 `/bpm/transfer-configure/my` & `/save` 生效且防自环/循环。
- [ ] **批量审批 & 套打归档闭环**：「待我审批」多选批量同意自动跳过含必填子表单的单据并返回跳过明细；打印模板支持主表/明细表/手写签名/防伪码渲染导出 PDF。
- [ ] **幂等与 OpenAPI / IM 闭环**：写接口支持 `X-Idempotency-Key` 30 秒防重；IM 审批卡片点击「同意/拒绝」实时回调并刷新卡片终态。

