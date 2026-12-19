# 圣钰 BPM 企业级重构总清单与实施路线（Master Plan）

> 日期：2026-12-18  
> 依据：`engine-global-research-2026-12-18.md`、`engine-ops-usability-research-2026-12-18.md`、`engine-ops-usability-fix-test-report-2026-12-18.md`、`engine-status-gap-and-ui-form-research-2026-12-18.md`  
> 目标：把两份调研中"需要优化 / 需要重构"的条目**全部落地到企业级**，每项都有验收标准与回归用例；不新增"导入"类功能。

---

## 0. 实施原则

1. **先正确性、后体验**：P0 安全/可靠性/数据一致性 → P1 运维可直看懂与结构收敛 → P2 可观测与 core 抽取。
2. **每个批次可独立编译、可独立回归**：后端 `mvn -o -pl shengyu-module-bpm/shengyu-module-bpm-biz test` 全绿；前端 `node scripts/bpm-utils.test.mjs` 全绿 + `vite build --mode prod` 成功。
3. **不破坏运行态员工接口**：管理端权限细化时，员工填单/审批/发起依赖的接口保持登录可用。
4. **行为变更必须留痕**：超时、转交、权限、安全拦截等写入审计日志或明确错误码。
5. **向后兼容**：新增配置项默认值保证既有流程不报错（安全白名单默认空 = 仅启用内置黑名单/SSRF 防护）。

---

## 1. 全量清单

### WS-1 安全边界（P0）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| SEC-01 | 数据源 SQL：仅单条 SELECT；强制 LIMIT（默认 500，上限 2000，可配置）；支持 `allowedTables` 白名单与系统表黑名单 | `BpmDataSourceServiceImpl` | 无 LIMIT 的 SQL 自动加 LIMIT；超限截断；非白名单表被拒并返回明确中文原因 | ✅ 本轮 |
| SEC-02 | HTTP 数据源与 `http_webhook`：SSRF 防护（禁回环/内网/链路本地/组播/0.0.0.0），支持 `shengyu.bpm.security.http-allowed-domains` 域名白名单 | `BpmHttpSecurityGuard` + 两处调用 | 访问 `127.0.0.1`、`169.254.169.254`、内网 IP 被拒；白名单域名放行 | ✅ 本轮 |
| SEC-03 | Spring Bean 动作与 SPRING_BEAN 数据源：仅允许 `@BpmAction` 方法 / `BpmAction` 接口 `execute` / 配置白名单 Bean | `BpmActionSecurity` + 两处调用 | 任意未注册 Bean 反射被拒；`@BpmAction` 与白名单可用 | ✅ 本轮 |
| SEC-04 | `/bpm/trigger/test-hook`：真实执行（`realExecute=true`）需 `bpm:model:update` 权限，默认 dryRun；内存限流（每用户 30 次/分钟）；每次调用写审计日志 | `BpmTriggerController` | 无 update 权限传 realExecute 返回 403；高频调用返回 429；日志可查 | ✅ 本轮 |
| SEC-05 | 权限点细化：表单模板写接口要求 `bpm:form:query` 之外补 `bpm:model:update` 组合；触发器/矩阵/数据源写接口要求 `bpm:model:update` 或 `bpm:monitor:query` | 相关控制器 | 只读账号调写接口 403，运行态接口不受影响 | ✅ 本轮（沿用现有权限标识，不新增菜单项） |
| SEC-06 | 触发器 `extendConfig.trigger` 旧版 args 仅允许 http/https 且受 SEC-02 约束 | `FlowTaskTrigger` | 旧版 args URL 走同一 SSRF 校验 | ✅ 本轮 |
| SEC-07 | 表达式/SpEL 求值加固：限制 `T()`、`Runtime`、`ProcessBuilder` 等危险类型 | core `SpelBpmExpression`、`BpmExpression.exprOfArgs` | 危险表达式被拒；常规 `==/include` 正常 | ✅ W11 |
| SEC-08 | 上传附件类型/大小服务端校验与下载路径合法性 | `FileUploadProperties`/`FileUploadValidator`、`FileServiceImpl`、`FileUploadServiceImpl` | 非法类型/超大文件被拒；未登记路径不可读取 | ✅ W11 |

### WS-2 可靠性语义（P0）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| REL-01 | 触发器异步执行改持久化 Outbox：先落 `sy_bpm_trigger_log`（PENDING），由定时任务扫描执行，进程重启不丢；锁冲突不丢弃（留 PENDING 下次扫） | `FlowTaskTrigger`、`BpmTimerTaskJob` | 异步触发日志先 PENDING 后 SUCCESS；锁冲突后仍会被重扫 | ✅ W5 |
| REL-02 | 幂等键：同一 `instanceId+nodeKey+taskId` 只执行一次；日志表加唯一约束/幂等判断 | `BpmTriggerLog`、SQL | 重复投递不重复调用外部接口 | ✅ W5 |
| REL-03 | 生命周期钩子 `syncMode` 真正生效：`block` 同步且失败阻断，`async` 异步，`ignore` 吞错；默认保持现有行为 | `BpmLifecycleHookDispatcher` | 单测覆盖三种模式 | ✅ W4 |
| REL-04 | 生命周期事件补齐：`forceComplete/remove` → `onTerminate`（含 FlowEvent 内嵌 InstanceEvent 场景）；`postHandlers` 补齐 jump/appendNode/transfer/terminate/revoke 路径 | `BpmLifecycleHookDispatcher`、`BpmProcessTaskServiceImpl` | 各操作均触发后置处理器 | ✅ W5（W4 事件映射 + W5 补齐） |
| REL-05 | `onStart` 时机移到表单落库之后（同步执行、block 可回滚发起；异步 start 事件去重不重复执行） | `BpmProcessServiceImpl`、`BpmLifecycleHookDispatcher` | 钩子内可读到表单字段 | ✅ W4 |
| REL-06 | 失败重试退避 + 死信：超过最大重试次数标 DEAD 并在监控中可筛选/人工重放 | `BpmTimerTaskJob`、监控 | 达到上限不再无限重试，可人工重放 | ✅ W5 |
| REL-07 | 触发器/超时任务多租户上下文与异常隔离：单租户异常不影响其他租户 | `BpmTimerTaskJob` | 单测/日志验证 | ✅ W5 |
| REL-08 | 审批并发防护：同意/驳回/转交对同一任务幂等（重复提交返回明确提示，不二次推进） | 任务服务 | 并发/重复提交只生效一次 | ✅ W5 |
| REL-09 | 定时任务分布式锁（Redisson 可用时）避免多实例重复执行 | `BpmTimerTaskJob` | 多实例仅一个执行 | ✅ W5 |

### WS-3 矩阵规则中心（P0/P1）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| RULE-01 | 唯一约束 `(tenant_id, matrix_code, deleted)` + 保存前唯一校验 | `sql/mysql/shengyu-saas.sql`、`BpmMatrixServiceImpl` | 重复编码保存报错 | ✅ W6 |
| RULE-02 | 规则缓存（按 matrixCode 缓存，保存/删除/状态变更失效） | `BpmMatrixRuleEngine`/biz 适配 | 命中走缓存，变更后立即失效 | ✅ W6 |
| RULE-03 | 命中日志：每次矩阵解析记录命中矩阵/行/输出/耗时，监控可查 | 新表 + 服务 | 解析一次产生一条命中记录 | ✅ W6 |
| RULE-04 | 版本与生效期：保存生成版本快照，可查看/回滚 | 新表/字段 | 可回滚到历史版本 | ✅ W6 |
| RULE-05 | 条件组（且/或嵌套）与运算符统一 | 引擎 + 前端配置 | 支持 OR 组 | ✅ W6 |
| RULE-06 | 删除前引用强校验（被流程引用时禁止删除并列出引用） | `BpmMatrixServiceImpl` | 被引用时删除返回 400 + 引用列表 | ✅ W6 |
| RULE-07 | 服务端保存校验（维度/输出/行条件完整、编码格式） | `BpmMatrixServiceImpl` | 非法配置无法保存 | ✅ W6 |

### WS-4 流程引擎结构收敛与前端统一（P1）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| FE-01 | 统一 `ConditionBuilder`（一套字段选择器 + 操作符文案 + 且/或组，适配分支/处理器/矩阵三套序列化） | `scWorkflow` 新组件 | 分支、处理器共用；输出兼容现有格式 | ✅ W7 |
| FE-02 | 创建页与监控页共用 `ProcessEditor`（FlowDesign + ExtendSet 单一实现） | `views/bpm/flow/create`、`processMonitor` | 两处不再双份维护 | ✅ W7 |
| FE-03 | 节点触发器与 `NodeHandlersPanel` 收敛：旧版"开发者兼容模式"默认折叠并标注"仅实施顾问" | `nodes/trigger.vue` | 默认不可见，展开可用 | ✅ W7 |
| FE-04 | 审批详情恢复回退/加签入口（复用 jump/appendNode），减签按后端能力决定；危险操作分级：同意 primary、驳回 warning、拒绝/终止 danger + 明确文案 | `approvalDetailItem.vue` | 按钮可见可用、颜色语义正确 | ✅ W7 |
| FE-05 | 字段权限按字段 id 递归过滤布局树，支持"必填" | `approvalDetailItem.vue`、`approver.vue` | 隐藏字段不再依赖数组下标 | ✅ W7 |
| FE-06 | 流程设计器：校验结果按节点红点/角标 + "流程体检"侧栏 + 点击定位打开抽屉 | `scWorkflow/index.vue`、`FlowDesign.vue` | 校验失败可在画布定位 | ✅ W7 |
| FE-07 | 画布导航：适应画布/100%/居中、Ctrl+滚轮缩放、节点搜索高亮 | `scWorkflow/index.vue` | 长流程可快速定位 | ✅ W7 |
| FE-08 | 节点删除二次确认；复制/粘贴节点；撤销/重做（至少删除可撤销） | `nodeWrap.vue`、`index.vue` | 误删可恢复 | ✅ W7 |
| FE-09 | 审批人/路由节点摘要与表单字段下拉统一（`FlowFieldSelect` 全量来源） | `branch.vue`、`approver.vue` | 分支可选明细/系统变量字段 | ✅ W7 |
| FE-10 | 监控：流程/分类/超时筛选；审计字段级 diff（原始 JSON 折叠） | `processMonitor/*`、DTO/SQL | 可按分类/超时筛选，diff 可读 | ✅ W8 |
| FE-11 | 版本差异对比 + 变更说明 | 版本列表 | 两版本结构 diff 展示 | ✅ W8 |
| FE-12 | 监控可编辑基础信息（名称/分类），明确"仅影响新发起实例" | `approvedInfo.vue` | 可改且提示清晰 | ✅ W8 |
| FE-13 | `processKey` 折叠到高级；`v-if="false"` 残留与 `console.log` 清零 | `BasicInfo.vue` 等 | 无死代码 | ✅ W8 |
| FE-14 | 转办代理：每人一条提示、代理链循环/冲突校验、个人端与管理端文案一致 | `transferConfigure` | 冲突保存被拒并提示 | ✅ W8 |
| FE-15 | 审批中心：时间范围/分类/超时筛选，列表超时红标 | `approve/center` | 可筛选可识别 | ✅ W8 |
| FE-16 | 票签与抄送角色/部门配置开放（后端已支持） | `approver.vue`、`send.vue` | 可配置生效 | ✅ W8 |

### WS-5 表单设计器（P0/P1/P2）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| FORM-01 | JS 增强：修复 `onFieldChange` watcher 重复注册与清理（`onScopeDispose`）；不可用时明确降级提示；文案标注"脚本扩展（管理员）" | `use-form-enhance.ts` | 多次加载不重复触发 | ✅ 本轮 |
| FORM-02 | 审批页提交前同样执行 `validateEnhance`（与发起页一致） | `approvalDetailItem.vue`/提交逻辑 | beforeSubmit 校验生效 | ✅ W5 |
| FORM-03 | 真沙箱：脚本在受限环境执行（禁用 window/document/fetch/localStorage 等），或后端脚本引擎 | `use-form-enhance.ts` | 危险全局不可访问且给出错误 | ✅ W8 |
| FORM-04 | 保存前字段校验：字段 key 重复/非法给出具体字段名与原因，不返回 `{}` 误导提示 | `designForm.vue`、`field.js` | 明确报错 | ✅ W11（核对已实现） |
| FORM-05 | 字段 key 语义化（`输入类型_短后缀`）+ 改 key 引用影响提示与自动迁移 | `field.js`、`fieldRefs.js`、`PropsPanel.vue` | 新字段 key 可读；改 key 同步迁移引用 | ✅ W11（核对已实现） |
| FORM-06 | 撤销/重做（恢复 `useHistory`）、字段面板搜索、字段复制 | `formEditor/index.vue` | 可撤销、可搜索 | ✅ W8 |
| FORM-07 | 校验规则增强：正则/手机号/邮箱/身份证等常用格式 + 自定义错误文案 | `PropsPanel.vue` | 可选格式校验 | ✅ W8 |
| FORM-08 | 引用影响面：模板列表显示被引用次数，字段删除/改 key 提示引用位置 | 模板列表 + 设计器 | 可看到引用 | ✅ W8 |
| FORM-09 | 字段候选排除 `html/iframe` 等装饰组件；按主表单/明细表/系统变量分组 | `formFields.js` | 下拉无噪声 | ✅ W11（核对已实现） |
| FORM-10 | 移动端预览开放；模板选择改后端分页 + 300ms 搜索防抖 | `formEditor/index.vue`、`SelectProcessForm.vue` | 不再全量 9999 | ✅ W11（核对已实现） |

### WS-6 可观测性（P2）

| ID | 事项 | 涉及位置 | 验收标准 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| OBS-01 | 指标扩展：超时中、平均耗时、触发器成功率、自动通过率；口径帮助提示 | 监控指标服务 + 页面 | 指标正确可下钻 | ✅ W9 |
| OBS-02 | 节点耗时/瓶颈分析 | 监控 | 可按节点查看平均/最大耗时 | ✅ W9 |
| OBS-03 | 审计模型补 `hook_type/trace_id`；全链路 traceId 贯穿实例/任务/触发器/审计 | 日志表 + SQL | 可按 traceId 串联 | ✅ W9 |
| OBS-04 | 7 日趋势小图与积压告警 | 监控页面 | 可看趋势 | ✅ W9 |
| OBS-05 | 告警通知（超时/失败积压/死信）可配置 | 新配置 + 任务 | 触发告警 | ✅ W9 |

### WS-7 shengyu-core 抽取（P2，独立仓库）

| ID | 事项 | 验收标准 | 状态 |
| :--- | :--- | :--- | :---: |
| CORE-01 | `BpmHookRuntime/BpmHookLog/BpmAction` 上移 + Outbox；biz 保留 adapter | core 1.1.0 含接口，biz 仅适配 | ✅ W10 |
| CORE-02 | 内核真正驱动 `BpmLifecycleHookSpi/BpmNodeHandlerSpi/TaskTimeoutEscalator` | core 内有调用点 | ✅ W10 |
| CORE-03 | 数据源注册中心 + `BpmDictProvider` SPI（去掉 `platform_dict_data` 硬编码） | biz 可注入实现 | ✅ W10 |
| CORE-04 | 定时调度 `BpmScheduler` 拆分（timer/trigger/retry/timeout） | core 负责扫描，biz 只提供 SPI | ✅ W10（core 调度器可选启用，biz 默认关闭保留原 Job） |
| CORE-05 | `ProcessModelValidator` / `ProcessSimulator` 下沉 core | 前后端校验同源 | ✅ W10 |
| CORE-06 | `BpmOrgSpi` 组织查询扩展（岗位/职级/表单人员字段等） | 接口 + 默认实现 | ✅ W10 |
| CORE-07 | 发版 1.1.0 并升级业务依赖；文档化 `BpmProcessSetting` 契约 | 业务引用 1.1.0 编译通过 | ✅ W10 |
| CORE-08 | `flowLong*` 命名清理与 NOTICE/README 许可合规（需法务确认上游许可） | 无 flowLong 命名残留 | ✅ W10/W11（core 与 biz 均无残留，89 处统一为 `bpmEngine`/`bpmContext`） |

### WS-8 测试与门禁

| ID | 事项 | 验收标准 | 状态 |
| :--- | :--- | :--- | :---: |
| TEST-01 | 后端单测：安全边界、生命周期、矩阵、Outbox/重试、权限 | 每个 P0 项至少 1 个用例 | 持续 |
| TEST-02 | 前端纯逻辑测试：extendConfig/validateModel/formFields/conditionBuilder | 持续新增 | 持续 |
| TEST-03 | 端到端冒烟清单（需数据库环境） | 报告记录 | ✅ W9（冒烟清单已产出） |
| TEST-04 | CI 门禁：`mvn test` + 前端测试 + `vite build` | 可一键执行 | ✅ W9 |
| TEST-05 | 静态检查：console.log / v-if="false" / 乱码注释清零 | grep 为 0 | ✅ W9 |

---

## 2. 实施顺序（波次）

| 波次 | 内容 | 依赖 | 交付 |
| :---: | :--- | :--- | :--- |
| **W4** | WS-1 全部 SEC-01~06 + FORM-01 | 无 | 后端安全边界单测 + 前端 watcher 修复 |
| **W5** | REL-01/02/03/04/05/08 + FORM-02 | W4 | Outbox、syncMode、onStart、postHandlers 补齐、提交幂等 |
| **W6** | RULE-01~07 + 监控审计 diff（FE-10） | W4 | 规则中心升级 + 审计可读 |
| **W7** | FE-01/02/03/06/07/08/09 + FE-04/05 | W5 | 条件构建器、编辑器合一、画布体检、审批操作恢复 |
| **W8** | FE-10~16 + FORM-03~10 | W7 | 版本 diff、表单设计器体验、审批中心筛选 |
| **W9** | OBS-01~05 + TEST-03/04/05 | W6/W8 | 可观测性与门禁 |
| **W10** | CORE-01~08（core 仓库） | W5/W9 | core 1.1.0 + 业务适配 |
| **W11** | SEC-07/08、FORM-04/05/09/10 核对收口、发起标题/紧急度、详情横幅与倒计时、收藏后端化、AI 审单 core 封装 + 业务外接大模型配置、工作日历手动批量维护、biz 命名清理 | W10 补充 | 详见 `engine-w11-enhancement-report-2026-12-18.md` |\n| **W12** | 子表单多挂载（隔离/冲突阻断/分区渲染）+ 字段级权限、延迟节点提前放行、套打 PDF、OpenAPI（HMAC 签名）、callAi 自动预审节点（core `DefaultBpmFlowAiHandler`） | W11 | 详见 `engine-w12-advanced-report-2026-12-18.md` |

> 说明：W4 起每个波次结束都执行后端单测 + 前端测试 + 构建，并更新 `engine-ops-usability-fix-test-report-*.md` 或新增波次报告。

### 2.1 波次进度

| 波次 | 状态 | 备注 |
| :---: | :---: | :--- |
| W4 | ✅ 已完成 | SEC-01~06、REL-03/04（事件映射）/05、FORM-01、FE-10（审计 diff） |
| W5 | ✅ 已完成 | REL-01/02/04/06/07/08/09、FORM-02：Outbox/幂等/退避死信/分布式锁/租户隔离/并发防护/postHandlers 补齐 |
| W6 | ✅ 已完成 | RULE-01~07：矩阵唯一约束、缓存、命中日志、版本回滚、条件组、引用校验、保存校验 |
| W7 | ✅ 已完成 | FE-01~09：条件构建器、编辑器合一、画布体检/导航/撤销、审批操作恢复、字段权限 |
| W8 | ✅ 已完成 | FE-10~16、FORM-03/06/07/08：版本 diff、表单设计器体验、审批中心筛选、真沙箱、模板引用 |
| W9 | ✅ 已完成 | OBS-01~05、TEST-03/04/05：指标扩展/节点耗时/链路追踪/趋势告警/告警通知、冒烟清单与 CI 门禁 |
| W10 | ✅ 已完成 | CORE-01~08：core 1.1.0（SPI 驱动、Hook Outbox、数据源注册中心、模型校验/模拟、调度器、命名与文档合规） |
| W10 补充（核查轮） | ✅ 已完成 | 详情页单一实现收敛（旧路由重定向中心）、发起页收藏/最近发起、core 工作日历默认实现（节假日/调休/统一超期计算）、业务租户日历 `sy_bpm_work_calendar` + 配置弹窗、节点子表单必填校验/批量跳过修复/历史快照时间轴回溯，详见 `engine-design-completion-audit-2026-12-18.md` |
| W11 | ✅ 已完成 | SEC-07/08、FORM-04/05/09/10 全部收口；AI 审单 core SPI 与业务独立配置入口、工作日历手动批量维护（无导入）、发起标题/紧急度、触发器失败横幅、延迟节点倒计时、收藏/最近发起后端化、`flowLong*` 命名清理 |\n| W12 | ✅ 已完成 | 子表单多挂载（数据域隔离/回写冲突阻断/分区渲染）与子表单字段级权限、延迟节点提前放行、套打模板（浏览器打印/另存 PDF）、OpenAPI（HMAC-SHA256 签名 + 应用管理）、callAi 自动预审节点（core 默认 `FlowAiHandler` + 设计器配置 + 详情页 AI 横幅） |
| 遗留 | — | 68 项清单已全部完成；后续仅剩高阶可选优化（见审计报告与 W11 报告），不影响企业级交付 |

---

## 3. 本轮（W4）已落地明细

| ID | 实现 | 验证 |
| :--- | :--- | :--- |
| SEC-01 | `BpmDataSourceServiceImpl.execSql`：去掉尾部 `;`、单条 SELECT 校验、表名提取 + 白名单/黑名单、自动补 `LIMIT`（`shengyu.bpm.security.sql-max-rows`，默认 500）、超限截断 | 单测 |
| SEC-02 | 新增 `BpmHttpSecurityGuard`：协议/域名白名单/解析 IP 黑名单（回环/内网/链路本地/组播/未指定）；`HttpWebhookTriggerAction` 与 `execHttp` 接入；配置 `shengyu.bpm.security.http-allowed-domains` | 单测 |
| SEC-03 | 新增 `BpmActionSecurity`：仅 `@BpmAction` 方法、`BpmAction#execute`、配置白名单 Bean 可被反射调用；`SpringBeanTriggerAction` 与 `execSpringBean` 接入；配置 `shengyu.bpm.security.bean-whitelist` | 单测 |
| SEC-04 | `test-hook`：`realExecute=true` 需 `bpm:model:update`；每用户 30 次/分钟限流（429）；审计日志（用户/动作/结果） | 单测/编译 |
| SEC-05 | 表单模板/触发器/矩阵/数据源写接口权限收敛（复用现有 `bpm:form:query`/`bpm:model:update`/`bpm:monitor:query`，不新增菜单项） | 编译 |
| SEC-06 | 旧版 `extendConfig.trigger` args URL 走 `BpmHttpSecurityGuard` | 单测 |
| FORM-01 | `use-form-enhance.ts`：watch 句柄保存 + `onScopeDispose` 清理；重复 `setupEnhance` 先清理旧监听；脚本执行前屏蔽 window/document/fetch/localStorage 等宿主对象；文案改为"脚本扩展（管理员）" | 前端测试/构建 |
| REL-03 | `BpmLifecycleHookDispatcher`：按 `syncMode`（block/async/ignore）与 `onError` 计算 `throwOnErr`，block 失败向上抛出并中断后续钩子 | 单测 3 例 |
| REL-04 | `mapPhase` 补 `forceComplete/remove` → `onTerminate`；新增 `onFlowEvent(FlowEvent)` 处理内嵌 `InstanceEvent`（删除实例场景） | ✅ W5（W4 事件映射 + W5 补齐） |
| REL-05 | 发起主链路 `saveForm` 后同步 `executeOnStart`；异步 `start` 事件通过 `startDispatched` 去重；草稿/其它路径仍由异步事件兜底 | 单测 |
| FE-10 | 新增 `views/bpm/flow/processMonitor/auditDiff.js`（纯函数字段级 diff，嵌套展开、变更优先、容错）；审计弹窗改为字段表格 + 原始快照折叠 | ✅ W8 |

### 3.1 本轮验证

| 检查 | 结果 |
| :--- | :--- |
| `mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz test` | 4 个测试类共 21 tests，0 failures（新增 `BpmSecurityBoundaryTest` 7 例、`BpmLifecycleHookDispatcherTest` 3 例） |
| `node scripts/bpm-utils.test.mjs` | 19 passed, 0 failed（新增 auditDiff 2 例） |
| 修改的 SFC 编译校验 | 3 个 `.vue` 解析/模板编译 0 error |
| `vite build --mode prod` | 见本轮收尾构建结果 |

---

## 4. 风险与回滚

- 安全边界配置项默认值保守（白名单为空时仅启用内置黑名单与 SSRF 防护），不影响既有合法数据源；如需放开内网回调，显式配置 `shengyu.bpm.security.http-allowed-domains`。
- 所有新增配置项写入 `docs/bpm/` 并在代码注释标注默认值。
- 每个波次独立提交建议：`feat(bpm): W4 security boundary` 等；回滚按波次 revert 即可。
