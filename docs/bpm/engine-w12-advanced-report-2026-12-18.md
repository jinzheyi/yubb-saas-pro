# 流程引擎 W12 高阶能力落地报告（2026-12-18）

> 本文是「剩余高阶可选项」的落地报告：子表单多挂载（含调研结论）、子表单字段级权限、延迟节点提前放行、套打 PDF、OpenAPI、callAi 自动预审节点。
> 前置文档：`engine-design-completion-audit-2026-12-18.md`（第四节）、`engine-w11-enhancement-report-2026-12-18.md`。

---

## 一、子表单多挂载：调研结论与设计（重点）

### 1.1 调研结论（回应"多挂载会不会乱掉"）

**你的判断有道理，但"乱掉"的根源不是"挂多个"本身，而是三个数据学问题**：

| 风险 | 乱掉的具体表现 | 根因 |
| :--- | :--- | :--- |
| 字段互相覆盖 | 两张子表单都有 `input_xxx` 字段，合并成一份 formData 时后写覆盖先写 | **数据域合并** |
| 回写互相覆盖 | 两个子表单的字段都映射到主流程变量 `amount`，条件分支判断结果随机 | **回写映射冲突** |
| 展示与校验混乱 | 多张表单连成一片，不知道哪个字段属于哪张表单，报错不指向具体表单 | **渲染/校验不隔离** |

只要这三个问题被结构性解决，多挂载是安全的——泛微 e-cology 的"节点附加表单/子表单多挂载"采用的正是**分区隔离渲染 + 独立数据域 + 配置期冲突阻断**。

### 1.2 落地设计（防乱三原则）

1. **数据域隔离**：每张子表单的快照独立存储 `nodeSubFormData = {subForms:[{templateId, templateName, formStructure, formData}...]}`，**绝不合并 formData**，同名字段 Key 不会互相覆盖。旧格式 `{templateId, formData}` 兼容解析。
2. **回写冲突配置期阻断**：同一节点内（跨子表单）`writeBackMappings.targetVarKey` 不允许重复——设计器保存时拒绝并提示冲突的子表单名与变量名；后端 `checkProcessModel` 二次校验（`checkSubFormWriteBackConflicts`）；运行期兜底 first-wins + warn 日志。
3. **分区渲染 + 分区校验**：
   - 审批页每张子表单独立卡片（`补充表单 1/3` 编号 + 名称），独立 `er-form-preview` 实例；
   - 校验逐张进行，报错前缀「『子表单名』校验未通过」；
   - 历史快照（`verticalStep`）同样分卡片展示，兼容新旧两种快照格式。

**软上限 3 张/节点**（选择器与设计器双重限制并提示），防止审批页过长影响体验；若需更多组信息，建议用一张表单内的分组/明细表。

### 1.3 实施明细

| 端 | 文件 | 改动 |
| :--- | :--- | :--- |
| 前端设计器 | `scWorkflow/nodes/approver.vue` | 多选子表单（≤3）、折叠面板逐张配置「必填策略 / 回写规则 / 字段级权限」、保存写 `extendConfig.subFormConfigs`（兼容 `subFormConfig` 单挂载与 `actionUrl` 旧格式）、冲突即时提示 |
| 前端设计器 | `scWorkflow/select.vue` | 子表单选择上限 1 → 3 |
| 前端详情 | `approve/components/approvalDetailItem.vue` | 多卡片渲染、逐张校验（名称前缀报错）、提交组装 `{subForms:[...]}` |
| 前端历史 | `bpm/components/verticalStep.vue` | 多快照分卡片展示，兼容旧单挂载格式 |
| 后端 | `BpmProcessTaskServiceImpl` | `resolveNodeSubFormConfigs`（多/单/历史格式）、`parseSubFormSnapshot`（新旧快照）、`validateNodeSubFormRequired`（逐张必填校验）、`extractSubFormWriteBackArgs`（按 templateId 隔离取值、冲突 first-wins + warn） |
| 后端 | `BpmProcessServiceImpl.checkProcessModel` | 新增 `checkSubFormWriteBackConflicts` 全树回写冲突校验 |
| 后端 | `TaskApprovalVO` | 新增 `subFormConfigs` 字段（配置列表 JSON 下发详情页） |

## 二、子表单字段级权限

- 配置：每张子表单独立「字段级权限」表（`fieldPermissions: [{id, label, opera, required}]`，`opera`: 0 只读 / 1 编辑 / 2 隐藏），与主表单权限交互完全一致（隐藏字段不渲染、只读禁用、仅编辑态可勾必填）。
- 详情页 `applyFieldPermissions`：按字段 id 过滤布局树（隐藏）、`options.disabled`（只读）、`options.required`（必填），逐张子表单独立应用。
- 保存模型时仅下发非默认权限行，保持模型 JSON 精简。

## 三、延迟节点提前放行

- **接口**：`POST /bpm/process-task/timer/early-release/{taskId}`，权限=流程发起人或管理员（`UserSession.isAdmin` 或实例 createId）。
- **语义**：对 `TaskType.timer` 任务提前执行 `bpmEngine.autoCompleteTask`（与调度器到期执行同一链路），意见记录「延迟节点提前放行」，`args.earlyRelease=true` 供审计。
- **前端**：详情页倒计时条每条定时节点增加「提前放行」按钮（确认弹窗说明权限与效果），成功后刷新详情。
- 非定时任务调用直接拒绝（"仅定时/延迟节点任务支持提前放行"）。

## 四、套打 PDF

- **表**：`sy_bpm_print_template`（form_template_id 可空=通用、HTML content、paper、is_default、status）。
- **模板内容**：HTML + 占位符 `${字段Key}` + 系统变量 `${processName}/${createBy}/${createTime}/${processNo}/${instanceId}`。
- **接口**：`/bpm/print-template/page|list-by-form|get|save|delete`；默认模板按表单唯一（保存时清除同表单其它默认）。
- **前端**：
  - 管理页「工作流中心 → 套打模板」（`views/bpm/flow/printTemplate/index.vue`）；
  - 打印弹窗（`printer.vue`）新增「套打模板」选择器：选中后实时渲染占位符替换结果，支持「套打打印 / 导出 PDF」。
- **PDF 导出方式**：浏览器打印对话框「另存为 PDF」（与打印同一链路，纸张 `@page size: A4`）。不引入服务端 PDF 依赖，避免字体/排版兼容问题；如后续需要服务端 PDF，可在 `BpmPrintTemplate` 渲染结果上接 `openhtmltopdf` 之类引擎（预留演进点）。

## 五、OpenAPI（第三方接入）

- **表**：`sy_bpm_open_app`（app_key / app_secret / scopes / allowed_ips / expire_time / status）。
- **鉴权**：HMAC-SHA256 签名。请求头 `X-Bpm-AppKey` / `X-Bpm-Timestamp` / `X-Bpm-Nonce` / `X-Bpm-Signature`；
  签名串 = `METHOD\nPATH\nTIMESTAMP\nNONCE\nSHA256(body)`，时间戳误差 ≤ 300 秒（防重放），支持 IP 白名单与密钥过期。
- **端点**（`/open-api/bpm`，scope 按应用授权，`*` 为全部）：

| 端点 | scope | 说明 |
| :--- | :--- | :--- |
| `POST /process/start` | `process:start` | 发起流程（operatorId 必传，作为 FlowCreator） |
| `GET /process/get` | `process:query` | 查询实例状态（状态/当前节点/businessKey 等） |
| `POST /task/approve` | `task:approve` | 同意任务（支持意见/参数） |
| `POST /task/reject` | `task:reject` | 拒绝任务 |

- **管理页**：「工作流中心 → OpenAPI 应用」（列表脱敏、新增一次性展示 Key/Secret、重置密钥、禁用/删除、接入说明）。
- **多租户**：鉴权通过后按应用 `tenantId` 恢复租户上下文；`operatorId` 显式传入（外部系统代指定用户操作）。

## 六、callAi 自动预审节点（对标泛微"智能审批/预审"）

- **core（`com.shengyu.framework.bpm.core.ai` 新增）**：`DefaultBpmFlowAiHandler` 实现既有 `FlowAiHandler` SPI（`SimpleCreateTaskHandler` 在节点配置 `callAi` 时自动调用）：
  - `execute`：桥接 `BpmAiReviewService`（W11 的结构化审单）→ `AiResponse`（decision/advice/variables/confidence）；
  - `processAiResponse`：**置信度 ≥ 阈值**且建议 AGREE/REJECT → 自动通过/自动拒绝当前审批任务；否则**转人工**（保留任务，决策统一记录 `REVIEW`，原始建议写入 `aiAdvice` 供详情页展示）；失败/降级永不阻断人工链路；
  - `decideRoute`：条件/路由分支的 AI 决策（返回目标分支 NodeKey）；
  - 流程变量约定：`aiDecision` / `aiAdvice` / `aiRiskLevel` / `aiSummary`。
- **自动配置**：`ShengyuBpmAutoConfiguration.flowAiHandler`（`@ConditionalOnMissingBean`，业务可自定义覆盖）。
- **模型接入**：复用 W11 业务侧「系统管理 - AI 模型配置」（OpenAI 兼容，`BpmAiModelClientImpl`），core 不绑定厂商 SDK。
- **设计器**：审批节点「操作权限」页新增「AI 自动预审（callAi）」配置（启用/智能体标识/置信度阈值/低置信度策略/补充提示词），写入 `callAi` + `extendConfig.aiConfig`。
- **详情页**：新增「AI 自动预审」横幅（建议通过/拒绝/人工复核 + 风险等级 + 摘要 + 意见）。
- **IM 卡片**：按此前要求继续搁置，待移动端同步推进。

## 七、SQL 变更清单

| 文件 | 内容 |
| :--- | :--- |
| `sql/mysql/upgrade-print-template-openapi.sql` | `sy_bpm_print_template`、`sy_bpm_open_app` 建表 + 菜单 506910000000013/014 + 租户套餐授权 |
| 已同步追加 | `shengyu-saas.sql`、`shengyu-bpm.sql` |

## 八、验证结果（门禁）

| 检查 | 结果 |
| :--- | :--- |
| core 单测 | **20 tests**（新增 `DefaultBpmFlowAiHandlerTest` 4 例）0 failures |
| 业务 `bpm-biz` 单测 | **71 tests**（新增 `BpmW12OpenApiAndPrintTest` 6 例）0 failures/0 errors |
| 业务 `infra-biz` 单测 | 5 tests 0 failures |
| 前端纯逻辑测试 | 30 passed |
| SFC 校验 | 190 文件 BAD 0 |
| 静态检查 | 4 项全部 OK |
| 生产构建 | `vite build --mode prod` 通过 |

## 九、遗留与建议

- 端到端冒烟需在数据库/Redis 环境按 `engine-e2e-smoke-checklist-2026-12-18.md` 执行（新增：多子表单提交/回写、提前放行、套打打印、OpenAPI 签名调用、callAi 转人工/自动通过）。
- OpenAPI 当前为同步签名鉴权；如需对接 OAuth2 授权码模式可挂到平台 `PlatformOAuth2OpenController` 体系。
- 套打为浏览器打印/另存 PDF；服务端 PDF（盖章版式）可作为后续演进。
- core 仓库 `master-bpm` 分支改动（含本轮 `DefaultBpmFlowAiHandler`、自动配置）仍待确认后提交。


---

## 十、本地环境端到端冒烟执行（2026-12-18 追加）

在本地 MySQL/Redis + `shengyu-server`（profile=local）按上文清单完成自动化冒烟：**主链路 10/10 通过**（多子表单提交、快照持久化、回写驱动条件分支 amount=666→「大额复核」、必填拒绝、延迟节点提前放行、callAi 降级转人工、OpenAPI 签名正反用例、菜单授权链路、工作日历、套打模板）。

冒烟同时完成新菜单授权落地（`sql/mysql/upgrade-menu-auth.sql`：`tenant_menu` 补录 + 租户套餐 `menu_ids` 补发（含老库无 BPM 菜单的兜底全量补发）+ `platform_role_menu`/`system_role_menu` 按父菜单继承授权 + 超管兜底），登录用户菜单树验证含「AI 模型配置/套打模板/OpenAPI 应用」。

### 冒烟发现并修复的缺陷（详见 `engine-e2e-smoke-checklist-2026-12-18.md` 附录）

1. OpenAPI 端点未进 `security.permit-all-urls` / `tenant.ignore-urls` → 签名调用被登录拦截（已补配置）。
2. `sy_bpm_print_template`/`sy_bpm_open_app` 建表缺 `creator_name`/`updater_name`（BpmBaseDO 映射）→ 分页 500（已补列，升级 SQL 同步修正）。
3. OpenAPI `getByAppKey` 被租户行级拦截 → 改 `TenantUtils.executeIgnore` 跨租户查询。
4. `FlowTaskListener` 丢弃 `subFormSnapshot` → 多挂载快照不落库（已补拷贝）。
5. `earlyReleaseTimerTask` 发起人比较 `Long.equals(String)` 恒 false（已修）。
6. 老库 schema 漂移（`sy_bpm_trigger_log.idempotent_key/trace_id`、矩阵版本两表缺失）→ 已按仓库 schema 补齐。

### 验证汇总（含冒烟后回归）

| 检查 | 结果 |
| :--- | :--- |
| 本地 E2E 冒烟主链路 | **10/10 通过** |
| 业务 `bpm-biz` 单测 | 71 tests 0 failures |
| 前端纯逻辑测试 / SFC / 静态检查 | 30 passed / 190 BAD 0 / 4 项 OK |
| 生产构建 | `vite build --mode prod` 通过 |
