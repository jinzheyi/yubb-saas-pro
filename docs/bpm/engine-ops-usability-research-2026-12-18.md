# 圣钰 BPM 第二轮深度调研：运维可直看懂、可操作的企业级流程引擎打磨方案

> 日期：2026-12-18　｜　范围：`shengyu-module-bpm`（后端 165 文件 / 14,941 LOC）+ `shengyu-ui-admin-vue3/src/{views/bpm,components/flowComponents}`（前端 341 文件 / 48,086 LOC）+ core 制品 `shengyu-spring-boot-starter-bpm:1.0.1`
> 原则：**不新增任何"导入/导出/模板市场"类功能**；只做现有能力的细节打磨、去伪存真、前后端对齐与必要的推翻重构；目标 = 运维不找开发就能看懂、能配、能改、能排障。
> 方法：只读走查（不修改业务代码）。所有结论均给出文件与行号，可逐条复核。

---

## 0. 本轮结论摘要

现有"流程办理 + 表单管理 / 流程模型 / 流程监控 / 转办配置"的**骨架是齐全的**，问题不在"缺功能"，而在**同一件事有三套写法、后端能力前端没开门、开关是假的、保存会静默丢配置、以及大量开发术语直接暴露给运维**。最痛的不是缺功能，而是运维"配了但不生效 / 保存后配置没了 / 报错不知道错在哪"。

**必须先修的 7 个 P0（会导致配置丢失、假功能、卡死操作）：**

| # | 问题 | 一句话后果 |
|---|------|-----------|
| P0-1 | 监控端"流程编辑"保存扩展设置时**丢弃 `lifecycleHooks`**（`processMonitor/ExtendSet.vue:214` 只回传 10 个字段，`approvedInfo.vue:393` 走 `updateProcessModel` 全量覆盖 `processSetting`） | 运维在监控里改一次模型，全局前后置钩子（beforeSubmit/onStart/onApproveEnd/onTerminate）**静默清空** |
| P0-2 | 5 个节点抽屉用 `this.form.extendConfig = {...}` **整体覆盖**（`approver.vue:494/499/512`、`promoter.vue:136`、`subProcess.vue:332/378`、`delayProcess.vue:174`、`trigger.vue:260/283`） | 打开节点再保存，节点上已配的 `triggerConfig`、`matrixConfig`、`preHandlers` 等**未回填的键被丢掉** |
| P0-3 | 转办配置的"**生效流程范围** `processScope`"从落库到运行**全链路无人使用**（`BpmTransferConfigureServiceImpl.java:135` `getTaskTransfer(String userId)` 不看流程；`FlowTaskListener.java:174`、`BpmTimerTaskJob.java:366` 调用处也不传流程） | 运维以为只代理 A 流程，实际**所有流程都被代理** |
| P0-4 | 监控"触发器异常"指标卡是**假筛选**（`BpmProcessInstanceMonitorDTO` 无 trigger 维度字段，`BpmQueryMapper.xml:426` 无对应条件，`processMonitor/index.vue` 的 `filterByMetric('trigger', [])` 只 `reload()`） | 运维点进去看到的还是全量列表，找不到异常实例 |
| P0-5 | 超时策略只给 0 自动通过 / 1 自动拒绝（`approver.vue:166-171`），后端 2 升级上级 / 3 自动转办 + `timeoutFallbackUserId` **无 UI**；且 2/3 找不到人时**照样把任务顺延 24h 且不记日志**（`BpmTimerTaskJob.java:394` 无条件 `expireTime = now + 24h`） | 运维无法配升级/转办；配了没生效也查不到痕迹 |
| P0-6 | "发起人自选一个人"（`selectMode=1`）被强制要求 **≥2 个候选人**（`approver.vue:596` 校验 `assignees.length < 2`、`approver.vue:643` 写死 `minSelected: 2`） | 运维按界面提示"自选一个人"却死活保存不了，只能去猜 |
| P0-7 | 审批意见**附件能力后端全链路支持、前端 6 个弹窗全部 `v-if="false"` 隐藏**（`consentOrRefuseDialog.vue:89`、`deliverToReviewDialog.vue:34`、`rollbackDialog.vue:13`、`addSignDialog.vue:33`、`reviewDialog.vue:11`、`jumpApproveDialog.vue:13`；后端 `TaskApprovalDTO:37` 等 12 个 DTO 都有 `fileArgs`） | 审批人无法传附件佐证，只能线下传文件 |

**结构性问题（P1，决定"专业感/企业级"）：**
1. **审批详情有两套实现**：在用的 `approve/components/approvalDetailItem.vue` 与被摘掉路由的 `approve/detail/index.vue`（`router/modules/bpm.ts` 无此路由，`printer.vue:130` 的打印链接 `/#/approve/detail?id=` 直接 404；旧页还残留 `1111`、`{{ active }}` 调试输出）。
2. **扩展设置两套分叉**：创建页 `ExtendSet.vue` 有 5 类设置 + 4 个生命周期钩子；监控页 `processMonitor/ExtendSet.vue` 只有 4 个开关，且保存会丢钩子（P0-1）。
3. **自动化的两套写法**：节点级 `trigger.vue`（`triggerConfig`，暴露 `extendConfig.trigger` 类名与 `args` JSON）与节点前后置处理器 `NodeHandlersPanel`（可读规则 + 沙箱试算）并行存在，语义重叠、界面割裂。
4. **三套条件语法**：分支条件用 SpEL 风格（`== != > >= < <= include notinclude`，`SpelBpmExpression`）；处理器规则用 `eq/ne/contains/in/not_in/gt/gte/lt/lte/empty/not_empty`（`BpmRuleConditionEvaluator`）；矩阵用 `eq/ne/in/like/range/dept_tree`（`BpmMatrixRuleEngine`）。同一份流程，运维要学会三种"如果"的写法。
5. **后端有能力、前端没开门**：审批人类型 7"部门"（`FlowTaskActorProvider.java:222` 已实现）前端 `setTypeOptions` 无；8"指定候选人"枚举存在但 `getTaskActors` 未处理；票签 `voteSign` 枚举存在但 `examineModeOptions` 只有 1/2/3；转交后端支持 0 转办 / 1 委派 / 2 代理（`BpmProcessTaskServiceImpl.java:1172-1207`），前端只给了"转办"；回退/加签入口在详情页被整段注释（`approvalDetailItem.vue:236-249`），减签后端无接口。
6. **发布前校验是空壳**：`create/FlowDesign.vue:64` 与 `processMonitor/FlowDesign.vue:94` 的 `validate()` 永远 `resolve()`；真正的 8 类校验只在后端 `BpmProcessServiceImpl.saveDto:624 / updateProcessModel:879` 抛字符串（"存在多个条件表达式为空""必须存在审批节点"），运维在画布上得不到任何定位提示。
7. **开发者概念裸露**：12 个节点抽屉都有 `el-input v-model="form.nodeKey" placeholder="请填写nodeKey"`（`approver.vue:42`、`branch.vue:76`、`promoter.vue:32`、`routeBranch.vue:40`…），`save()` 还会 `请填写nodeKey`；版本历史按钮叫"签出"（git 术语）；"谁可以发起"在 `BasicInfo.vue:210` 被 `v-if="false"` 隐藏却与发起人节点重复。
8. **调试残留与伪功能**：bpm 视图 + flowComponents 共 **81 处 `console.log`**（含 `7777777`、`1111`、`tagsView1111===>`）、**29 处 `v-if="false"`**（如 `create/index.vue:15`"最近保存：6 分钟前"、`create/ExtendSet.vue:12/138/156` 三个整块伪功能区、`monitor/ExtendSet.vue:14/69/93/105`）。这些东西运维能看到"像坏了"的空白区，也增加维护噪声。

---

## 1. 运维真实动线：从建到改到排障，卡在哪

| 步骤 | 运维现在要做什么 | 卡点 |
|------|------------------|------|
| ① 建表单 | 表单管理 → 设计 → 模板列表（`flow/form/index.vue`） | 模板列表一次拉全量（`SelectProcessForm.vue` `pageSize:9999`）；字段引用总览漏 `inclusiveNodes`（`FormDesign.vue:211-214`），包容分支引用的字段显示"未被引用" |
| ② 建流程 | 流程模型 → 新建（基础信息/表单/流程设计/扩展设置） | `processKey` 自动生成但直接把输入框给运维；名称 `maxlength=15` 太短；`BasicInfo.vue:210` "谁可以发起"藏着不显示；`create/index.vue:87` 调试日志；`validate()` 空壳，保存才被后端字符串报错拦下 |
| ③ 配节点 | 画布加节点 → 抽屉配置审批人/表单权限/操作权限/处理器 | 加节点弹层 11 个入口无分组无搜索（`addNode.vue`）；每个抽屉都要填 `nodeKey`；`approver.vue:494` 保存丢未知键；`setType=4` 自选一人被要求选 2 人；`setType=2/6` 强行把 `directorMode` 置 1 并显示"连续主管终点" |
| ④ 配自动化 | 节点"前后置处理器"（`NodeHandlersPanel`）或节点"触发器"（`trigger.vue`） | 两套东西并存；节点级触发器还暴露 `extendConfig.trigger`（类名）和 `args` JSON；`triggerActions` 只硬编码 `http_webhook/system_log`，`/bpm/trigger/actions` 失败时静默 `catch(() => {})`；`system_log` 没有配置区；切换 `actionCode` 不清空 `paramMappings` |
| ⑤ 发布 | 列表点发布/启用 | 失败只有一个后端字符串，不定位到节点；版本历史叫"签出"，无两版本差异对比 |
| ⑥ 监控 | 指标卡 → 筛选 → 详情/干预 | "触发器异常"点进去假筛选；`handleState` 里 `dictList` 恒为空数组（`processMonitor/index.vue`），状态映射永远命中不了；无按流程/分类筛选（后端 DTO 支持 `processId/processCategoryId`，前端 `data.ts` 搜索项没有）；无批量操作 |
| ⑦ 改流程 | 监控 → 修改 → 流程设计 / 扩展设置（`approvedInfo.vue` 2 个 tab） | 改不了基础信息和表单；保存扩展设置会丢 `lifecycleHooks`；保存后无"变更前后对比"（后端 `sy_bpm_audit_log` 已存 before/after JSON，UI 不展示） |
| ⑧ 代理/转办排障 | 转办配置（管理端）+ 流程中心"我的代理设置"（个人端） | "生效流程范围"是假的（P0-3）；代理只在"指定成员"节点自动生效（`FlowTaskListener.java:171`），角色/部门/矩阵节点不生效且无提示；同一人多条代理只能有一条（`checkUserIdUnique`）但界面不说明；无"当前生效中"标记、无终止/立即生效、无冲突提示 |

---

## 2. P0 逐条证据与修复动作

### P0-1 监控端保存扩展设置丢失 `lifecycleHooks`

- 证据：`processMonitor/ExtendSet.vue:214-250` 的 `getData()` 手工拼出 `{allowRevocation, allowRevocationNextNode, allowCcAfterEnd, ..., oaMessageFlow}`，**没有** `lifecycleHooks`；`approvedInfo.vue:366-396` 把它当作完整 `processSetting` 传给 `updateProcessModel`；后端 `BpmProcessServiceImpl.java:885` 直接 `setProcessSetting(toJson(dto.getProcessSetting()))` 覆盖。
- 影响：创建页配置的 4 个全局钩子（`beforeSubmit/onStart/onApproveEnd/onTerminate`）在监控端任何一次"保存"后消失，且无任何提示，线上表现为"审批通过后业务联动不再触发"。
- 修复（最小改动）：`getData()` 改为 `{ ...existingProcessSetting, ...displayedFields }`（浅合并保留未知键）；`setData/updateCompInfo` 时把 `flowInfo.processSetting` 完整缓存；同时把 `lifecycleHooks` 面板直接复用 `create/ExtendSet.vue` 的组件抽成公共 `ProcessExtendSetting.vue`。

### P0-2 节点抽屉覆盖 `extendConfig`

- 证据：`approver.vue:494` `this.form.extendConfig = { formConfig: operateTable }`，仅手工回填 `subFormConfig/preHandlers/postHandlers/matrixConfig`（`L517-523`），**未回填 `triggerConfig`**；`L499/L512` 自定义业务表单分支再次整体覆盖；`promoter.vue:136`、`subProcess.vue:332`、`delayProcess.vue:174`、`trigger.vue:283` 同型。
- 影响：任何节点只要"打开-保存"，其它已配置的扩展键静默丢失；尤其 `trigger.vue` 与 `approver.vue` 互相覆盖。
- 修复：统一一个工具函数 `mergeExtendConfig(form, patch) => ({ ...(form.extendConfig || {}), ...patch })`，所有节点保存前只 patch 自己负责的键；`show()` 时不再整体赋值，只在 `form.extendConfig ||= {}` 上按 key 写。并在 `scWorkflow` 保存时加一条"extendConfig 键集合只允许增加"的调试断言（`import.meta.env.DEV`）。

### P0-3 `processScope` 假生效

- 证据：实体 `BpmTransferConfigure.java:52` 与 DTO/前端选择器都存在；运行期 `BpmTransferConfigureServiceImpl.java:135-149` `getTaskTransfer(userId)` 调 `selectBpmTransferConfigureByUserId(userId, now, 1)`，**无 processKey 参数**；`FlowTaskListener.java:174` 与 `BpmTimerTaskJob.java:366` 调用同样不传流程。
- 修复（二选一，建议选 A）：
  - A. 落地：`getTaskTransfer(String userId, String processKey)`，`getTaskTransfer` 内部按 `processScope` 过滤（空=全部），`FlowTaskListener` 从 `hisInstance.getBusinessKey()`、定时任务从 `extInstance.getProcessKey()` 传；mapper 查询加 `process_key` 条件。
  - B. 若短期不落地：把前端 `transferConfigureModal.vue` 与流程中心代理抽屉里的"生效流程范围"移除或置灰并标"暂未生效"，绝不能留一个假的必填项。

### P0-4 监控指标卡假筛选

- 证据：`BpmProcessMonitorServiceImpl.java:199-244` `getMonitorMetrics()` 的 `triggerErrorCount` 是整个 `sy_bpm_trigger_log` 中 `execStatus in (2,3)` 的计数（**不区分流程、不区分实例**）；`BpmProcessInstanceMonitorDTO` 字段只有 category/process/name/currentNode/instanceId/businessKey/state/createId/时间/业务数据，**没有触发器异常维度**；`BpmQueryMapper.xml:426-490` 无对应 join；前端 `processMonitor/index.vue` `filterByMetric('trigger', [])` 仅 `reload()`。
- 修复：
  1) 后端 DTO 增加 `Boolean triggerError`，`selectPageInstance` 加 `EXISTS (SELECT 1 FROM sy_bpm_trigger_log tl WHERE tl.instance_id = fhi.id AND tl.exec_status IN (2,3))`；
  2) 指标卡点击传 `triggerError: true`；
  3) 指标口径修正：`triggerErrorCount` 改为"存在未恢复异常触发器的流程实例数"（`COUNT(DISTINCT instance_id)`），否则卡片数字与列表条数永远对不上，运维会认为系统在骗人。

### P0-5 超时策略只开放 0/1，2/3 静默失败

- 证据：后端 `BpmTimerTaskJob.java:286-397` 完整实现 `termMode=2`（升级部门负责人→上两级祖级负责人）与 `termMode=3`（先查 `getTaskTransfer`，再取 `extendConfig.timeoutFallbackUserId`）；结束处**无条件** `update.setExpireTime(now + 24h)`，即使 `targetUserId` 为空也一样；`escalateToLeader` 只取 `actors.get(0)`（会签场景只升级第一个人的上级）。前端 `approver.vue:166-171` 只有"自动通过/自动拒绝"两个 radio，`timeoutFallbackUserId` 无任何 UI。
- 修复：
  1) 前端加 2/3 两项，选 2 时说明"升级为该处理人的上级主管（最多回溯两级）"；选 3 时展示"兜底处理人"选择器（写 `extendConfig.timeoutFallbackUserId`），文案说明优先用其个人代理配置；
  2) 后端 2/3 找不到目标时：写 `sy_bpm_trigger_log` 或新增一条 `actionType='TIMEOUT_NO_TARGET'` 审计记录，并把节点状态呈现为"超时待处理"而不是静默顺延；
  3) 会签场景按 actor 循环升级，或明确只支持"或签/单人"节点并在前端禁用该选项。

### P0-6 自选一人被要求 2 个候选人

- 证据：`approver.vue:593-597` `const config = selectModeOptions_config[this.form.selectMode]; if (assignees.length < 2) return ElMessage.warning(\`${config.label}至少需要选择 2 个候选人\`)`；`approver.vue:643` `const limit = { minSelected: 2 }`（原注释里的 `minSelected: 1` 在 `config.ts:104-130` 被注释掉）。
- 修复：限制值回到 `selectModeOptions_config`：1→`{min:1,max:1}`、2→`{min:2}`、3（自选角色）→`{min:1}`；校验改 `assignees.length < limit.minSelected`。同时 `selectModeChange` 切换模式时清理旧候选并提示。

### P0-7 代理仅在"指定成员"节点生效 + 多人重复转交

- 证据：`FlowTaskListener.java:171` `if (NodeSetType.specifyMembers.eq(nodeModel.getSetType()))` 才查代理；循环里对每个 actor 调 `transferTask(bpmTask.getId(), ...)`，会签多 actor 时同一任务被多次转交。
- 修复：去掉 `specifyMembers` 前置条件（代理应对人不对节点类型，只要 `actorType=user` 就应生效）；转交只做一次——先判断"该任务当前处理人里有人配置了有效代理"再选出目标，避免循环内重复 `transferTask`；并在任务详情里标一条"由 XX 代理（配置来源：转办配置）"。

### P0-8 审批附件能力被隐藏

- 证据：前端 6 处 `v-if="false"` 附件上传；后端 `TaskApprovalDTO.java:37`、`TaskTransferDTO.java:43`、`TaskRefuseDTO.java:38`、`TaskAppendNodeDTO.java:56`、`RejectTaskDTO.java:39`、`TaskCarbonCopyDTO.java:41`、`TaskReclaimDTO.java:34`、`ProcessApprovalDTO.java:34` 全部带 `List<FileArgs> fileArgs`，`BpmProcessTaskServiceImpl` 里都 `approvalContent.setFileArgs(dto.getFileArgs())`。
- 修复：勾上 6 个弹窗的附件区即可（注意 `FileUpload` 与 `fileArgs` 结构对齐 `FileArgs`），同时 `approvalDetailItem` 的审批记录渲染核对附件展示。这是一条"改 6 行、体验提升一个档次"的项，优先级应高于任何新功能。

---

## 3. P1：能力已做、前端没开门 / 两套实现分叉

| 项 | 后端事实 | 前端现状 | 建议 |
|----|----------|----------|------|
| 转交三态（转办/委派/代理） | `transfer(dto)` 按 `type` 0/1/2 分别 `transferTask/delegateTask/agentTask`（`BpmProcessTaskServiceImpl.java:1172-1207`），且校验"不能转交给当前处理人" | `deliverToReviewDialog.vue` 只有"转交"一个 radio（`type:'0'`），且 `assigneesItemObject` 初值 `{}`，`.length` 恒 `undefined` 导致校验逻辑形同虚设 | 加"转办/委派/代理"三选一，附一句人话说明差异；修正校验；委派要能"归还"（后端 `resolveTask` 已有） |
| 回退 / 加签 / 减签 | `jump`（`L1415`）、`appendNode`（`L1403`，`type==9` 前加签）都有接口；**无减签接口** | `approvalDetailItem.vue:236-249` 把"回退/加签"整段注释、减签 `v-if="false"`；`rollbackDialog.vue` 还在但无入口 | 决定取舍：要么补入口（回退复用 `jump`，加签复用 `appendNode`，并在节点操作权限里 `allowRollback/allowAppendNode` 已存在）；要么把 `rollbackDialog.vue/loseSignDialog.vue/addSignDialog.vue` 与 `allowAppendNode` 文案（"允许加签/减签"）一并收敛，别留"开关打开却无按钮"的坑 |
| 审批人类型 7/8 | `FlowTaskActorProvider.java:222` 实现 7=部门（`flwTaskActorDepartmentUserList`）；8=`designatedCandidate` 枚举存在但 `getTaskActors` **无分支**，会落到"请选择设置流程处理人" | `config.ts` `setTypeOptions` 只有 1/2/3/4/5/6/9 | 7 部门直接开放（选部门即可）；8 要么在 `getTaskActors` 实现，要么从 `NodeSetType` 移除，避免"枚举有、功能无" |
| 票签 `voteSign` | core `PerformType.voteSign` 存在 | `examineModeOptions` 仅 1 顺序 / 2 会签 / 3 或签 | 与 core 确认票签的票数规则是否可用；不可用则显式不暴露，可用则在审批方式里给"票签（过半数通过）" |
| 抄送节点 | 后端 actor provider 支持用户/角色/部门（`getActorType`） | `send.vue` 只能选人，`ccSubmit/allowSelection/remind` 三个复选框，无角色/部门、无"抄送去重" | 抄送人支持选角色/部门（沿用 `use-select`），增加"同一人只抄送一次"说明 |
| 节点级触发器 vs 前后置处理器 | `trigger.vue` 的 `triggerConfig` 与 `NodeHandlersPanel` 的 `preHandlers/postHandlers` 都进 `extendConfig`，执行时机 `FlowTaskTrigger` / `BpmNodeHandlerExecutor` 各自实现 | 两套 UI：一套是"类名+JSON"，一套是"向导+沙箱" | **收敛为一套**：节点级触发器只保留触发时机/延迟配置，具体动作全部用 `NodeHandlersPanel`；删掉 `extendConfig.trigger` 与 `args` 手填 JSON 的高级区（或折叠到"高级（仅管理员）"并默认关闭） |
| 详情两套实现 | `approvalDetailItem.vue`（中心/监控复用）与 `approve/detail/index.vue`（未挂路由）都在 | 旧页含 `1111`、`{{ active }}`、硬编码测试表单；`printer.vue:130` 的分享链接指向不存在的 `/#/approve/detail` | 删除旧页与 `approve/detail` 引用；`printer` 链接改为 `/bpm/center?instanceId=...`（或补一条正式路由），并核对二维码可用 |
| 扩展设置两套 | 创建页 5 类 + 生命周期钩子；监控页 4 开关 | 见 P0-1 | 抽公共组件，创建/监控都用它 |
| 监控编辑只有 2 tab | `approvedInfo.vue:150-160` `componentsArr` 只有"流程设计/扩展设置" | 监控不能改流程名称、分类、管理员、表单 | 增加"基础信息"tab（只读或可改名称/分类），表单差异走"修改表单"入口；明确监控改的是"实例模型快照"还是"流程定义"——目前是实例（`updateProcessModel` 写 `BpmExtInstance`），界面必须写清楚，否则运维以为改了流程模板 |

---

## 4. P1/P2：让运维"直接看懂"的信息设计

### 4.1 节点摘要（画布上的 `toText`）现在看不出关键信息

- `approver.vue:690-720`：`setType=4/5/6` 走 default，只显示"发起人自选/发起人自己/分管领导"——**不显示实际选的候选人、自选模式、连续主管层数**；`setType=2` 显示"第 N 级主管"，与标签"部门负责人"不一致；`setType=9` 只显示 `matrixCode`（无矩阵名、无兜底人）。
- `routeBranch.vue`：`toText` 只返回 `${routeNodes.length}条动态路由`，看不出跳到哪个节点。
- `branch.vue`/`mergeBranch.vue` `toText` 用 `operatorType.find(...).label` 与 `expressionFormList.find(...)?.label`，找不到就抛错（非必填字段直接被 `getExpressionFormList` 过滤掉，见 4.2）；`mergeBranch` 同样受影响。
- `parallelBranch.vue`/`passBranch.vue`/`rejectBranch.vue`：抽屉 `el-main` 为空（能点开、没内容），`passBranch/rejectBranch` 无条件配置区，自动通过/自动拒绝等同于无条件执行。
- 修复：
  1) 统一 `toText` 兜底（`find(...)?.label ?? item.operator ?? '未设置条件'`），不能因为一个字段被删就白屏；
  2) 审批人摘要显示"类型 + 关键参数"（如"指定成员：张三、李四"、"部门负责人：发起人部门"、"审批矩阵：费用矩阵"、"发起人自选（一人）"）；路由分支显示"满足条件 → 跳转到「财务复核」"；
  3) 空抽屉三选一：补配置项（`passBranch` 加"通过条件"）、改成纯展示卡、或不允许添加。

### 4.2 条件配置的能力与信息不对称

- 分支条件的字段候选来自 `branch.vue:195` `formStructure.fields.filter(item => item.options.required === true)`：**只能选"必填的主表字段"**，非必填字段、子表列（key 形如 `subKey.colKey`）、系统变量（`instanceId/startUserId/startUserName`）都选不到；而处理器 `HandlerRuleDialog` 用 `FlowFieldSelect` 能选全部主表字段 + 明细表列 + 系统变量（`flowComponents/scWorkflow/utils/formFields.js`）。
- 三套条件语法（见摘要第 4 条）应统一为一个 `ConditionBuilder` 组件，输出三种后端结构（SpEL 条件组 / `BpmRuleConditionEvaluator` 的 `RuleCondition` / 矩阵规则），至少做到：**同一套字段选择器、同一套操作符下拉文案、同一套"且/或"组**。运维不该知道"分支用 ==，处理器用 eq"。
- 矩阵规则的操作符（`eq/ne/in/like/range/dept_tree`）与处理器规则不同，也应在统一组件里按"规则类型→可用操作符"切换，并在选择器旁给出例子（"金额 ≥ 5000"），而不是让运维背名字。

### 4.3 开发者概念收口

| 概念 | 现状 | 改造 |
|------|------|------|
| `nodeKey` | 12 个抽屉直接给输入框 + 保存强校验"请填写 nodeKey" | 节点创建时自动生成（如 `node_<type>_<seq>`），界面**只显示不可编辑**，放进"高级"折叠或只读文本；后端发布校验保留重复/空校验 |
| `extendConfig.trigger`（`TaskTrigger` 全限定类名）/`args` JSON | `trigger.vue` 高级开发者模式直接暴露给运维 | 折叠到"高级（仅实施顾问）"并默认关闭；主流程只用 `NodeHandlersPanel` |
| 版本"签出" | `historyProcessList.vue` 按钮 tooltip"签出"（git checkout） | 改名为"**基于此版本重新编辑**"，并在确认框写清"将生成新版本 V(n+1)，不影响在途实例" |
| `processKey` | `BasicInfo.vue` 直接给输入框，自动生成 `FLOW_xxxxxx` | 默认自动生成并只读，放"高级"里允许手工覆盖（带格式校验与唯一性提示） |
| `actionCode`/`dsCode`/`beanName` 等 | `trigger.vue`、`HandlerRuleDialog` 分组展示 | 保留分组但把面向运维的"系统内置/后端业务动作/通用外部集成"三组顺序固定、默认展开"系统内置"，后两组折叠并标注"需研发配合" |
| `allowAppendNode` 文案"允许加签/减签" | 减签实际无接口 | 文案与能力对齐（见 P1 表） |

### 4.4 发布前校验（把后端 8 类校验搬到画布）

后端 `BpmProcessServiceImpl.java:897-916` 已沉淀全部规则：节点重名、自动通过/拒绝必须在条件分支内、路由必须配分支、子流程必须选流程、抄送必须配人、指定成员必须配人、条件表达式/子节点为空、条件节点 key 重复、必须存在审批节点。`saveDto:624` 发布时调用。

前端应实现同规则 **实时校验**（`FlowDesign.validate()` 改为真实校验，在 `create/index.vue` 的 `submitHandler` 与 `validateTabs` 里收集）：

- 有问题的节点直接在画布上打红点 + 右下角"流程体检"面板列出"节点「财务复核」未设置审批人"这类可读文案，点击可定位并打开该节点抽屉；
- 校验不通过时"保存/发布"按钮给出可点击的清单，而不是 toast 一句后端异常。

### 4.5 页面细节清单（低风险、高感知）

1. `processMonitor/index.vue`：`handleState` 中 `const dictList:any = []` 恒空 → 状态色/文案永远走默认；改为 `useDict('flow_instance_state')` 或静态映射；`onModelEdit/handleDelete/handleAdd` 空实现 → 删除入口或补实现；"未操作者"列展示原始 `BpmTaskActor` 对象，改为"姓名（角色/部门）"。
2. 监控搜索：补"流程分类/流程"选择（后端已支持 `processCategoryId/processId`）与"发起时间"范围（`beginTime/endTime` 已支持），恢复被注释掉的"已完成"筛选或删掉。
3. `create/index.vue:15` 与 `create/business.vue:11` 的"最近保存：6 分钟前"`v-if="false"`：要么做草稿自动保存（`ItemDrawer` 已有 `saveAsDraft` 与草稿 tab），要么删掉这行模板。
4. `create/ExtendSet.vue` 3 个 `v-if="false"` 伪功能块（批量处理/秒批提示/快捷审批、转发设置、效率统计）与 `BasicInfo.vue:210` 隐藏的"谁可以发起"：确认取舍后删除或实现，别留半截 DOM 和 hash 化类名（`_1zQ9x381ImhBju8yBmxOez`）。
5. `create/ExtendSet.vue` 的死代码 `vParameterInput/insertParameter/queryParamsList` 与 `approvedInfo.vue` 的 `window.modelContentConfig = ...` 全局污染清理。
6. `approve/center/index.vue` 批量审批：文案区分"**批量同意**"与"**批量拒绝（将终止流程）**"，避免误把"拒绝"当"驳回"；跳过原因（含附加子表单）已有明细弹窗，保留；确认 `draft` tab 与创建页草稿打通。
7. 驳回/拒绝/终止三词统一：产品里"拒绝=终止流程（`refuse`）"、"驳回=退回节点（`rejection`）"、"终止=运维强制终止"，建议在按钮与二次确认里写清后果（"拒绝后流程将直接结束，不可继续"）。
8. `FormDesign.vue:211-214` 补 `inclusiveNodes` 递归；`openFieldRefOverview` 已覆盖处理器/矩阵，可再加 `routeBranch.conditionList` 的字段引用。
9. `SelectProcessForm.vue` 全量 `pageSize:9999` 改为后端分页搜索（表单模板接口已有 page 接口）；`group/index.vue` 关键词搜索从"仅 blur/enter"改为输入防抖。
10. `FormDesign.vue` 工具栏"从模板库导入/另存为模板"按你的要求**不再扩展**，保持现状即可；本轮不新增任何导入类入口。

---

## 5. 泛微 / 大厂对标：只对"运维可直看懂能操作"这一列

| 泛微 e-cology 的做法 | 圣钰现状 | 差距 | 用现有能力的打磨动作 |
|---------------------|----------|------|---------------------|
| 节点"前附加操作/后附加操作"以**列表 + 顺序 + 条件**呈现，每条操作有中文名与参数摘要，可上下移动；出错时流程停在节点并留痕 | `NodeHandlersPanel` 已有列表 + 条件摘要 + 同步/异步 + 失败策略 + 沙箱，但顺序不可拖拽、无"最近一次执行结果"回看 | 中 | 列表加拖拽排序（或上/下移）；节点摘要显示"前置 2 项 / 后置 1 项"（approver 已有 `handlerTotalCount` 计数，推广到所有节点）；把 `sy_bpm_trigger_log` 的最近结果挂到处理器行尾 |
| 30+ 种"处理方式"（岗位、分部、安全级别、表单字段找人、动作流找人、逐级上级…） | 7 种（1/2/3/4/5/6/9），另有 7 部门已实现未开放，8 指定候选人枚举存在未实现 | 中 | **不追数量**：把 2/6/7 的语义做清楚（部门负责人 vs 连续多级主管 vs 分管领导，标签、摘要、空人时的处理策略一致），再开放票签 |
| 出口条件用统一的"条件编辑器"，字段来源包含主表/明细/系统变量，操作符中文可读 | 分支只能选必填主表字段；三套操作符语法 | **大** | 统一 `ConditionBuilder`（见 4.2），这是本轮最值得投入的重构 |
| 节点"附加规则"可对**同一节点**配置多种触发时机（提交时/退回时/超时） | 现有 `onAction: approve/reject/all` 已具备，但节点级 `trigger.vue` 另起炉灶 | 中 | 收敛为一套（见 P1 表"触发器 vs 前后置处理器"） |
| 流程"仿真测试/试运行" | 只有单条处理器沙箱 `/bpm/trigger/test-hook` | 中 | 可选做"整流程试跑"（用表单样例数据走一遍分支），但优先级低于上面的统一与校验 |
| 版本管理：可视化差异、回滚到指定版本、说明变更点 | 有版本列表 + "签出" + 预览，无 diff、无变更说明 | 中 | "签出"改名；版本列表加"与当前版本差异（节点增删改）"；发布时要求填变更备注（`remark` 已存在） |
| 表单字段级权限（只读/可编辑/隐藏）按节点生效 | `approvalInfo` 已下发 `formConfig`，`approvalDetailItem.vue:783-812` 按 `opera 0/1/2` 处理；但只对 `pendingApproval` 生效，旧详情页没生效；且按 `idx` splice `list` 有错位风险 | 中 | 只保留一套详情实现；隐藏字段改为按 `id` 过滤而非按索引 `splice`；抄送/已办节点若配置了"只读"也要生效 |
| 流程监控：按流程/状态/超时多维筛选、SLA 指标可下钻、异常处理留痕 | 指标卡 4 个但"触发器异常"假筛选、状态字典恒空、无按流程/分类筛选、无批量、审计日志 UI 无展示（`listAuditLogs` 接口已存在） | **大** | 修 P0-4、补筛选、把 `sy_bpm_audit_log` 的 before/after 以"字段变更表"展示（监控详情已有"干预审计"入口） |
| 流程分权管理 / 水印 / 二次校验 | 无 | 中 | 权限注解目前**全部注释**（`ProcessTaskController`、`TransferConfigureController`、`ProcessInstanceMonitorController` 等 12 个 Controller），这既是安全问题也是"谁能改流程"的治理问题，应与 P0 同批恢复 `@PreAuthorize` |
| 代理/转办：按流程范围、生效中标记、冲突校验、日志 | `processScope` 假生效；有循环代理校验与"同步转交在途待办"；无生效中标记/冲突提示/代理日志 | 中 | 落地 `processScope`；列表状态列改为"生效中/未开始/已过期/已禁用"四态徽标（按时间算）；加"代理日志"（复用 `sy_bpm_audit_log` 或 `transferExistingTasksIfNeeded` 的结果计数） |

---

## 6. 重构取舍：哪些直接推翻，哪些原地打磨

### 6.1 建议推翻重构（收益/风险比最高）

1. **`extendConfig` 更新机制**：废弃所有 `form.extendConfig = {...}` 赋值，统一 `patchExtendConfig(form, key, value)`（不可变合并）。涉及 `approver/promoter/subProcess/delayProcess/trigger` 5 个节点 + 未来所有节点。这一条同时根治 P0-1、P0-2。
2. **详情页收敛为一套**：删除 `approve/detail/index.vue`、`approve/components/approvalDetail.vue` 的重复逻辑，只保留 `approvalDetailItem.vue` 一个实现；`printer.vue` 链接修正；把"审批信息 / 流程图 / 触发器日志 / 审计日志"做成固定 4 个 tab。
3. **条件配置统一为一个 `ConditionBuilder`**：上游一套 UI（字段分组选择 + 操作符 + 值 + 且/或组），下游适配三种序列化（SpEL 条件组、`RuleCondition`、矩阵规则）。避免运维学三套语法，也避免 `branch.vue` 里 `operatorType.find(...).label` 这类炸点。
4. **流程编辑器组件共用**：`create/*` 与 `processMonitor/*` 现在是两份 `FlowDesign.vue`、两份 `ExtendSet.vue`、两份节点配置入口；抽成 `ProcessEditor`（`mode: 'create' | 'monitor'`），监控只多一个"变更备注"与"实例快照说明"。彻底消除 P0-1 这类分叉。
5. **节点配置抽屉 schema 化**：13 个节点抽屉目前是 13 份手写模板 + 手写 `show()/save()`，`show()` 的"回填"清单靠人肉维护（所以才会漏 `triggerConfig`）。改成每个节点声明 `fields` 与 `patchKeys`，由基座统一渲染与合并；短期内至少先落地统一 `patchExtendConfig` 与公共 `NodeDrawerShell`（header 标题编辑 + nodeKey 只读 + 底部保存/取消）。

### 6.2 建议原地打磨（低风险）

- `nodeKey` 自动生成 + 只读折叠（12 处）
- 超时项补齐 2/3 + 兜底人（`approver.vue`）
- 自选人数限制按 `selectMode` 取（`approver.vue:596/643`）
- 开启 6 个弹窗的附件上传（`v-if="false"` → 删）
- 转办配置：修 `processScope` 或隐藏字段；状态列改四态徽标
- 监控：修假筛选（后端加条件）、修 `dictList`、补流程/分类/时间筛选
- 节点摘要 `toText` 补关键信息 + 空值兜底
- 清理 81 处 `console.log` 与 29 处 `v-if="false"`（先清"会让人以为坏了"的空白区块与 `console.log('1111')` 类）
- 空抽屉（parallel/merge/pass/reject）补齐或改展示
- `FormDesign` 字段引用补 `inclusiveNodes`
- 恢复 12 个 Controller 的权限注解、`retryTriggerLog` 不再自动推进待办（上一轮 P0）

---

## 7. 优先级与排期建议（不含导入类功能）

**Batch 1（先止血，1–2 天，改动小、风险低）**
1. P0-1 监控扩展设置合并保存（保留 `lifecycleHooks`）+ 抽公共 `ExtendSet` 组件（可先只做合并，抽取放 Batch 2）
2. P0-2 五处 `extendConfig` 改 `patchExtendConfig`
3. P0-6 自选人数校验修复
4. P0-8 放开发起/审批弹窗附件
5. 清理 `console.log('1111'/'7777777')`、`approve/detail` 旧页与 404 打印链接、`processMonitor` 的 `dictList` 空数组

**Batch 2（把"假功能"变真，3–5 天）**
6. P0-3 `processScope` 落地（或先隐藏）
7. P0-4 监控触发器异常真实筛选 + 指标口径修正
8. P0-5 超时 2/3 UI + 兜底人 + 无目标留痕
9. P0-7 代理对非"指定成员"节点生效、避免重复转交
10. 转交三态（转办/委派/代理）、审批人类型 7 开放、`parallelBranch` 等空抽屉处置

**Batch 3（把"看懂"和"专业"做出来，1–2 周）**
11. 统一 `ConditionBuilder` + 一套字段选择器（主表/明细/系统变量）+ 三套序列化适配
12. 发布前实时校验（复用后端 `checkProcessModel` 9 条规则）+ 画布红点与"流程体检"面板
13. 节点摘要 `toText` 全量补全；`nodeKey` 自动生成只读；"签出"改"基于此版本重新编辑"
14. 节点级触发器与 `NodeHandlersPanel` 收敛为一套；高级 JSON 折叠默认关闭
15. 监控补齐流程/分类/时间筛选 + 审计 before/after 字段变更表
16. 12 个 Controller 恢复 `@PreAuthorize`

**Batch 4（体验精修，穿插进行）**
17. `addNode` 分组（流程控制/审批/抄送/自动化/外部集成）+ 搜索；`create` 与监控共用 `ProcessEditor`
18. 版本差异对比、表单模板分页搜索、关键词输入防抖、`FormDesign` 引用扫描补全
19. 矩阵/处理器/分支提示文案与示例统一；空状态与错误文案统一为"运维话术"（例："该节点未配置审批人，请先选择人员或改选'发起人自选'"）

---

## 8. 与上一轮报告的衔接

上一轮（`docs/bpm/engine-global-research-2026-12-18.md`）已覆盖：越权（12 Controller ~127 接口无权限注解）、`retryTriggerLog` 自动推进会签/待办、任意 SQL/Bean/URL 执行面、异步无 outbox、`BpmLifecycleHookDispatcher` 不读 `syncMode`、`onStart` 早于 `saveForm`、`forceComplete/remove` 未映射 `onTerminate`、`postHandlers` 未覆盖 jump/加签/转交/终止/撤销、矩阵缺版本/命中日志/缓存、`listMatrixReferences` 全表扫描、8 项 core 抽取清单、Phase 0–4 路线图。

本轮新增的是**"运维可直看懂、可操作"层面的证据链与打磨清单**，与上一轮不重复的部分集中在：
- 监控/转办/扩展设置的**配置保存与运行时一致性**（P0-1/2/3/4/5/7）；
- 节点抽屉的**设计模式缺陷**（覆盖式赋值、开发者概念裸露、空摘要、空抽屉）；
- **两套实现分叉**（详情、扩展设置、触发器、创建/监控编辑器）与**前端未开放的后端能力**（转交三态、部门、票签、附件、回退加签）；
- 面向泛微"运维所见即所得"的对标与**统一条件构建器 / 发布前校验 / 流程体检**三件套的重构路径。

> 说明：本轮为只读调研，未修改任何业务代码。上述行号基于当前工作区快照，若近两日有其他提交改动，位置可能偏移但问题描述可按关键词检索复核。
