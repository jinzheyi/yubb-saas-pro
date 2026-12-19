# W11 优化轮落地报告（2026-12-18）

> 承接 `engine-design-completion-audit-2026-12-18.md`「四、总落地状态与进一步优化点」，按用户要求自行安排落地顺序。
> 用户补充约束：工作日历由 `shengyu-core` 提供默认实现，业务侧仅提供**手动更新数据入口**（可放到其它菜单），**不做导入**；IM 卡片**搁置**，待后续移动端同步推进；AI 审单要做好功能并设计 `shengyu-core` 的封装抽取，业务侧提供**独立的外接大模型配置入口**（非必要不放入流程引擎内）。

---

## 一、落地顺序与结果

| 顺序 | 事项 | 结果 |
| :---: | :--- | :--- |
| 1 | SEC-07 core SpEL 表达式安全加固 | ✅ |
| 2 | 工作日历：core 提醒走工作日历 + 业务侧手动批量维护入口（无导入） | ✅ |
| 3 | AI 审单：core 封装抽取 + 业务侧独立大模型配置入口 + 详情页审单助手 | ✅ |
| 4 | 发起抽屉自定义标题 / 紧急程度 | ✅ |
| 5 | 详情页触发器失败顶部横幅 + 定时/延迟节点倒计时 | ✅ |
| 6 | SEC-08 附件上传类型/大小服务端校验与下载路径合法性 | ✅ |
| 7 | 收藏 / 最近发起后端化（跨设备） | ✅ |
| 8 | FORM-04/05/09/10 核对收口 | ✅（已实现，核对确认） |
| 9 | 业务侧 `flowLong*` 命名清理 | ✅（89 处） |
| 10 | 门禁验证与文档更新 | ✅ |

---

## 二、落地明细

### 2.1 SEC-07：core SpEL 表达式安全加固

- `SpelBpmExpression`：`T()` 类型引用白名单、危险关键字/方法黑名单，禁止 `new`、反射、类加载与系统命令，自定义 `TypeLocator` + `MethodResolver`。
- `BpmExpression.exprOfArgs`：字符串值转义单引号，避免条件值注入篡改表达式。
- core 单测补充安全用例（危险表达式被拒、常规 `==`/`include` 正常）。

### 2.2 工作日历（按用户要求：core 默认实现，业务手动维护，无导入）

- core：`TaskServiceImpl.calcWorkdayRemindTime`，`allowWorkMode` 下 `remindTime=N:d` 按 `WorkCalendarService.calcExpireTime` 顺延；超期时间同样统一走工作日历，避免节假日误提醒/误超时。
- 业务：新增 `BpmWorkCalendarBatchSaveDTO`、`IBpmWorkCalendarService.saveBatch`、`POST /bpm/work-calendar/save-batch`；`WorkCalendarDialog.vue` 支持**多选日期手动批量维护**（法定节假日/调休补班），便于每年按国务院节假日通知更新；`api/bpm/workCalendar.ts` 增加 `saveWorkCalendarBatchApi`。
- 入口仍在「流程模型管理 → 工作日历」，**不新增任何导入能力**。

### 2.3 AI 审单（core 封装抽取 + 业务独立配置入口）

**core（`com.shengyu.framework.bpm.core.ai`，不绑定任何厂商 SDK）**

| 类型 | 职责 |
| :--- | :--- |
| `BpmAiModelClient` | 业务系统实现的模型调用 SPI |
| `BpmAiReviewService` / `DefaultBpmAiReviewService` | 提示词组装、结构化 JSON 解析（兼容 Markdown 代码块）、失败或非结构化输出降级，不抛异常阻断审批 |
| `BpmAiReviewRequest` / `BpmAiReviewResult` / `BpmAiReviewOptions` / `BpmAiReviewHistoryItem` | 审单上下文、结果、选项与审批历史项 |
| `ShengyuBpmProperties.Ai` | `shengyu.bpm.ai.*` 配置；自动配置 `@ConditionalOnMissingBean(BpmAiModelClient.class)` 注册 `bpmAiReviewService` |

**业务系统**

- `system-api`：`AiModelApi` + `AiChatReqDTO` / `AiChatRespDTO`。
- `system-biz`：`sy_ai_model_config` 表、`AiModelConfigService(+Impl)`、`OpenAiCompatibleClient`（OpenAI 兼容 `/chat/completions`，超时/HTTP 错误/非 JSON 兜底）、`AiModelConfigController`（`/system/ai-model-config/list|get|save|delete/{id}|test/{id}`，权限 `system:ai-model-config:query/update`，API Key 脱敏、编辑留空保持原值）、`AiModelApiImpl`。
- 前端「系统管理 - AI 模型配置」页面（`views/system/aiModelConfig/index.vue`），**独立于流程引擎菜单**；`platform_menu` 新增 2600/2601 菜单。
- `bpm-biz`：`BpmAiModelClientImpl`（适配 `AiModelApi`）、`BpmAiServiceImpl`（从 `approvalInfo` 抽取表单数据、审批历史、当前节点，委托 core 服务）、`BpmAiController`（`POST /bpm/ai/review-summary`）。
- `application.yaml` 新增 `shengyu.bpm.ai.*`（enabled/超时/温度/maxTokens/表单截断/历史条数/自定义提示词），模型地址与密钥仍在业务侧独立配置页维护。
- 前端 `api/bpm/ai.ts` + `approvalDetailItem.vue` 的「AI 审单」抽屉：风险等级、建议动作、摘要、风险点、建议意见、复制、重新分析、降级提示。仅辅助展示，不改变审批决策链路。

### 2.4 发起抽屉标题 / 紧急程度

- 新表 `sy_bpm_instance_ext_info`（`instance_id` 唯一、`title`、`urgent`）+ DO/Mapper/`IBpmInstanceExtInfoService`（标题去空白、200 字截断、唯一键冲突回退更新、无变更跳过）。
- `ProcessStartDTO` 增加 `title` / `urgent`；`BpmProcessServiceImpl.launchProcess` 写入；`TaskApprovalVO` 与 4 个列表 VO（`BpmInstanceVO` / `PendingApprovalTaskVO` / `PendingClaimTaskVO` / `ProcessTaskVO`）增加字段，按 `fillProcessModeName` 模式在各分页方法批量补全，避免 N+1。
- 前端 `ItemDrawer.vue` 增加标题输入 + 加急勾选并传参；详情页头部与中心页列表展示加急标识与自定义标题。
- SQL：`sql/mysql/upgrade-instance-ext-info.sql`，已追加到 `shengyu-saas.sql` 与 `shengyu-bpm.sql`。

### 2.5 详情页横幅与倒计时

- 后端：新增 `BpmPendingTimerTaskVO`，`TaskApprovalVO.pendingTimerTasks`；`BpmProcessTaskServiceImpl.buildPendingTimerTasks(instanceId)` 返回当前待执行的 `PerformType.timer` 且 `expireTime != null` 的任务。
- 前端 `approvalDetailItem.vue`：触发器失败/彻底失败顶部 `el-alert` 横幅（点击切到触发器日志页签重试）；定时/延迟节点倒计时条（每秒刷新预计执行时间与剩余时间，`onUnmounted` 清理定时器）。

### 2.6 SEC-08 附件安全

- `FileUploadProperties`（`shengyu.file.upload.*`）：`maxSize` 默认 50MB、危险扩展名黑名单、可选允许扩展名白名单、`validateDownloadPath` 默认开启。
- `FileUploadValidator`：服务端统一校验大小与扩展名（黑名单优先、大小写不敏感）；接入 `FileServiceImpl.createFile` 与 `FileUploadServiceImpl.initMultipartUpload`。
- `FileServiceImpl.getFileContent`：开启 `validateDownloadPath` 时校验 `path` 已在 `infra_file` 表登记（`FileMapper.selectByPath`），防止猜测路径读取任意文件。
- `shengyu-server/src/main/resources/application.yaml` 新增 `shengyu.file.upload.*` 运维配置段（大小上限 / 黑名单 / 白名单 / 下载路径校验开关）。

### 2.7 收藏 / 最近发起后端化

- 新表 `sy_bpm_launch_favorite`、`sy_bpm_launch_recent` + DO/Mapper；`IBpmLaunchFavoriteService`（`getOverview` / `toggleFavorite` / `recordRecent`，最近发起保留 12 条、并发唯一键冲突兜底）。
- 接口 `/bpm/launch-favorite/overview|toggle|record`；前端 `api/bpm/launchFavorite.ts`，`center/index.vue` 由 localStorage 改为后端用户偏好，支持跨设备。

### 2.8 FORM 遗留项核对（确认已实现，无需改造）

| ID | 现状 |
| :--- | :--- |
| FORM-04 | `designForm.vue` 保存前逐字段校验，重复/空 key 给出「字段「X」与「Y」标识重复（key）」明确报错 |
| FORM-05 | `field.js` 语义化 key（`类型前缀_短后缀`）；`fieldRefs.js` 的 `collectFieldReferences` / `renameFieldKeyReferences` 支持改 key 影响提示与自动迁移，`PropsPanel.vue` 已接入 |
| FORM-09 | `formFields.js` 排除 `divider/html/iframe/spacer/button/title/image/text` 装饰组件，并按「主表单字段 / 明细表 / 系统内置变量」分组 |
| FORM-10 | 移动端预览开放（`previewPlatform === 'mobile'`）；`SelectProcessForm.vue` 后端分页（`PAGE_SIZE`）+ 300ms 搜索防抖，无全量 9999 |

### 2.9 设计器表达式求值去 `eval`

- `PropsPanel.vue` 的「宽度比例」配置原使用 `eval(data.value)`，构建时会产生安全风险告警，且等价于把设计器输入交给 JS 解释器。
- 新增 `packages/utils/arithmetic.js` 的 `evalArithmetic`：严格字符白名单 + 递归下降解析器，仅支持数字与 `+ - * /` 括号，不支持变量/函数/属性访问，非法或非有限结果返回 `NaN` 并给出中文提示。
- 前端纯逻辑测试新增 2 例（合法算式求值、任意代码/非法表达式被拒）。

### 2.10 命名清理

- 业务侧 89 处 `flowLongEngine` / `flowLongContext`（含测试反射字段名）统一为 `bpmEngine` / `bpmContext`，与 core 1.1.0 命名一致，行为不变。

---

## 三、门禁验证

| 检查 | 结果 |
| :--- | :--- |
| core 单测（`mvn -o -q -pl shengyu-spring-boot-starter-bpm test`） | 通过（含 SEC-07 安全用例、`BpmAiReviewServiceTest` 4 例） |
| `bpm-biz` 单测 | **65 tests，0 failures / 0 errors**（新增 `BpmW11LaunchEnhancementsTest` 7 例） |
| `infra-biz` 单测 | **5 tests，0 failures / 0 errors**（新增 `FileUploadValidatorTest`） |
| 前端纯逻辑测试 `bpm-utils.test.mjs` | **30 passed**（新增 `evalArithmetic` 2 例） |
| SFC 校验 `sfc-check.mjs` | 188 文件 BAD 0 |
| 静态检查 `bpm-static-check.sh` | 4 项全部 OK |
| 前端生产构建 | `vite build --mode prod` 通过，且不再出现 `eval` 安全告警 |
| 编译 | `shengyu-module-bpm-biz`、`shengyu-module-infra-biz`、`shengyu-module-system-biz` 均通过 |

---

## 四、剩余可选优化（不影响企业级交付）

- **P1**：节点子表单支持多挂载与字段级节点权限；延迟节点「提前放行」；工作日历按年份批量维护视图（仍为手动维护，不导入）；子表单数据参与打印模板。
- **P2**：套打 PDF 模板与防伪码、OpenAPI 网关（HMAC 验签）、`callAi` 自动预审节点、AI 审单结果落库留痕与模型调用审计。
- **搁置**：IM 卡片微审批（按用户要求，待后续移动端同步推进）。
- **待确认**：`shengyu-core` 仓库 `master-bpm` 分支改动（1.1.0 SpEL 加固、AI SPI、工作日历提醒）仍待提交；新增 `platform_menu` 菜单需在角色管理/租户套餐中授权；端到端冒烟需在数据库/Redis 环境按 `engine-e2e-smoke-checklist-2026-12-18.md` 执行。

---

## 五、SQL 变更清单

| 脚本 | 内容 |
| :--- | :--- |
| `sql/mysql/upgrade-work-calendar.sql` | `sy_bpm_work_calendar` 租户工作日历 |
| `sql/mysql/upgrade-ai-model-config.sql` | `sy_ai_model_config` + 系统管理菜单 2600/2601 |
| `sql/mysql/upgrade-instance-ext-info.sql` | `sy_bpm_instance_ext_info` 流程标题/紧急程度 |
| `sql/mysql/upgrade-launch-favorite.sql` | `sy_bpm_launch_favorite`、`sy_bpm_launch_recent` |

均已追加到 `sql/mysql/shengyu-saas.sql`；`upgrade-work-calendar.sql` / `upgrade-instance-ext-info.sql` / `upgrade-launch-favorite.sql` 亦追加到 `sql/mysql/shengyu-bpm.sql`。
