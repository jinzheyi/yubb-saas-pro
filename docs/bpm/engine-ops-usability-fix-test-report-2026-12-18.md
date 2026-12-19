# 流程引擎运维易用性优化落地与复测报告（2026-12-18）

> 依据 `docs/bpm/engine-global-research-2026-12-18.md`、`docs/bpm/engine-ops-usability-research-2026-12-18.md` 的调研结论，按 Batch 1~3 落地的企业级修复清单、自动化测试结果及业务功能点复测结论。

## 一、落地修复清单

### Batch 1：数据不丢、越权堵住、调试残留清理

| 编号 | 问题 | 修复内容 | 涉及文件 |
| --- | --- | --- | --- |
| P0-1 | 流程监控「扩展设置」保存会覆盖 `lifecycleHooks` 等未知设置 | `ExtendSet.vue` 保存时先合并原始 `processSetting`（`rawProcessSetting`），只覆盖界面字段，保留后端下发的未知键 | `views/bpm/flow/processMonitor/ExtendSet.vue` |
| P0-2 | 多个节点抽屉 `show()/save()` 整体覆盖 `extendConfig`，丢失触发器等配置 | 新增不可变合并工具 `patchExtendConfig`，5 类节点抽屉改为增量 patch；`approver.vue` 移除手工回填与 `directorMode` 强覆盖 | `scWorkflow/utils/extendConfig.js`、`nodes/approver.vue`、`promoter.vue`、`subProcess.vue`、`delayProcess.vue`、`trigger.vue` |
| P0-6 | 发起人自选人数校验与 selectMode 不匹配 | `getSelectModeLimit(mode)` 按自选单人/多人/角色分别校验候选人下限 | `nodes/approver.vue` |
| P0-8 | 审批弹窗附件区域被 `v-if="false"` 隐藏，审批记录不展示附件 | 新增 `ApprovalFileUpload` 组件（回传 `FileArgs{fileName,fileSize,url,fileType}`），6 个审批/监控弹窗启用附件；`verticalStep.vue` 展示附件链接 | `approve/components/ApprovalFileUpload.vue`、`consentOrRefuseDialog.vue`、`deliverToReviewDialog.vue`、`rollbackDialog.vue`、`addSignDialog.vue`、`reviewDialog.vue`、`processMonitor/jumpApproveDialog.vue`、`components/verticalStep.vue` |
| P0-1（后端） | 触发器补偿重试会把普通审批任务当触发器任务自动推进（等同自动同意） | `retryTriggerLog` 仅当待办为 trigger 任务（`performType=trigger` 或 `taskType=trigger`）时才 `executeTask`；其它任务只重放动作并记日志 | `framework/bpm/FlowTaskTrigger.java` |
| P0-7 | 代理配置只对「指定成员」节点生效；会签多人时同一任务重复转交 | `FlowTaskListener.handleCreateEvent` 对所有 user 类型处理人查询代理，同一任务转交一次后 `break`；新增按 `processId` 查询代理的重载 | `framework/bpm/FlowTaskListener.java`、`IBpmTransferConfigureService`、`BpmTransferConfigureServiceImpl` |
| 清理 | 调试残留、失效旧详情页、打印二维码地址 | 删除 52 处 `console.log`、`v-if="false"` 伪功能块；删除 `approve/detail` 与 `approvalDetail.vue`；打印二维码改为 `bpm/center?instanceId=...`；`approve/center` 支持 `?instanceId=` 直接打开详情 | 多文件 |

### Batch 2：生效范围、超时闭环、转办三态、审批人类型 7/8

| 编号 | 问题 | 修复内容 | 涉及文件 |
| --- | --- | --- | --- |
| P0-3 | 转办配置 `processScope` 不生效，代理作用全部流程 | `getTaskTransfer(userId, processId)` 按 `processScope`（逗号分隔/JSON 数组，忽略大小写）匹配流程 `processKey`；配置了范围但无 `processId` 时按不匹配处理，避免越权 | `BpmTransferConfigureServiceImpl.java`、`FlowTaskListener.java`、`BpmTimerTaskJob.java` |
| P0-5 | 超时「升级上级/自动转办」不可配置；无目标时静默失败 | 节点抽屉开放 `termMode=2 升级上级主管`、`termMode=3 自动转办` 及兜底处理人 `timeoutFallbackUserId`；后端无目标/多处理人跳过时写 `TIMEOUT_NO_TARGET` 审计并顺延超时时间；成功写 `TIMEOUT_ESCALATE/TIMEOUT_TRANSFER`；会签多人节点不静默只升级第一人；无登录态转交使用系统身份 `BpmCreator.of("0","系统")` | `nodes/approver.vue`、`job/BpmTimerTaskJob.java`、`service/impl/BpmProcessTaskServiceImpl.java` |
| P0-4 | 监控「触发器异常」指标与列表筛选口径不一致 | 指标改为按 `DISTINCT instance_id` 统计 `exec_status IN (2,3)` 的流程实例数；列表 DTO 增加 `triggerError`，SQL 增加 `EXISTS` 子查询；前端指标卡点击下钻传 `triggerError=true` | `BpmProcessMonitorServiceImpl.java`、`BpmProcessInstanceMonitorDTO.java`、`mapper/BpmQueryMapper.xml`、`processMonitor/index.vue` |
| 转交 | 转交方式仅支持部分类型，提交类型/人员校验有误 | 转交弹窗支持 转办(0)/委派(1)/代理(2) 三态并带说明；修复 `assigneesItemObject` 类型与空数组校验 | `approve/components/deliverToReviewDialog.vue` |
| 审批人 | 审批人类型 7「部门」后端已支持但前端未开放；类型 8「指定候选人」后端无解析分支 | 前端开放类型 7（部门多选 + 认领/全部参与策略 + 校验）；后端 `FlowTaskActorProvider` 补充 `designatedCandidate`（setType=8）与指定成员同源的解析分支；`toText` 摘要补全（成员/角色/部门/主管/矩阵/自选） | `nodes/config.ts`、`nodes/approver.vue`、`framework/bpm/FlowTaskActorProvider.java` |
| 抽屉补全 | 自动通过/自动拒绝/并行分支抽屉无配置内容；节点触发器 `system_log` 无说明 | 补全合法说明与保存逻辑、分支名称校验、`system_log` 无需配置提示 | `nodes/passBranch.vue`、`rejectBranch.vue`、`parallelBranch.vue`、`trigger.vue` |
| 转办列表 | 状态仅「启用/禁用」，无生效范围与服务端校验 | 列表展示四态徽标（未开始/进行中/已过期/已禁用）与「生效流程范围」列；保留后端自代理/循环代理/时间倒挂校验与 `processScope` 弹窗配置 | `transferConfigure/data.ts`、`transferConfigure/index.vue` |

### Batch 3：发布前校验、条件文案、摘要补全、权限与搜索

| 项目 | 修复内容 | 涉及文件 |
| --- | --- | --- |
| 条件分支崩溃 | 修复 `operatorType.find(...).label` 在旧数据/异常值下崩溃；新增 `getOperatorLabel` 安全取文案；字段名回显补齐主表/明细/系统变量映射，不再仅限 `required=true` 字段 | `nodes/config.ts`、`nodes/branch.vue`、`mergeBranch.vue`、`routeBranch.vue`、`utils/formFields.js` |
| 发布前校验 | 新增纯函数 `validateProcessModel`（与后端 `ModelHelper` 规则对齐并补充可读定位）：空流程/无审批节点、审批人未配置（1/3/7）、抄送未配置、nodeKey 重复/缺失、条件分支多默认分支/条件为空、路由分支未选目标/无进入条件/目标不存在、自动通过/拒绝必须在条件分支内且无后续节点、子流程/延迟/触发器配置缺失、并行/包容分支校验；接入创建流程与监控修改模型页 | `scWorkflow/utils/validateModel.js`、`create/components/FlowDesign.vue`、`processMonitor/FlowDesign.vue`、`create/index.vue` |
| nodeKey 收口 | 12 个节点抽屉移除手工 `nodeKey` 输入框，缺失时自动生成；`ensureNodeKeys` 修正为不覆盖 `routeNodes` 的跳转目标引用 | `nodes/*.vue`、`utils/extendConfig.js` |
| 摘要补全 | `approver.vue` 补审批人类型 2/4/5/6/7/9 与多人审批方式摘要；`routeBranch.vue` 展示每条路由跳转目标节点名称并做 HTML 转义 | `nodes/approver.vue`、`nodes/routeBranch.vue` |
| 字段引用总览 | `scanNodeFieldRefs` 补 `inclusiveNodes`、路由分支 `conditionList`、触发器参数映射、子流程输入/输出映射 | `create/components/FormDesign.vue` |
| 添加节点面板 | 11 个节点入口分 3 组（审批与流转 / 分支与路由 / 自动化与扩展）并支持关键词搜索 | `nodes/addNode.vue` |
| 历史版本 | 「签出 / 确定签出? / 签出成功」改为运维可理解的「启用此版本（当前生效版本将转为历史版本）」 | `group/components/historyProcessList.vue`、`listGroup.vue` |
| 监控搜索 | 新增发起人、发起开始/结束时间条件并透传；优化 `createId` SQL 同时支持用户 ID 与姓名匹配 | `processMonitor/data.ts`、`processMonitor/index.vue`、`mapper/BpmQueryMapper.xml` |
| 权限加固 | 9 个管理类控制器 69 个接口增加 `@PreAuthorize`（按现有菜单权限标识 `bpm:model:*` / `bpm:monitor:query` / `bpm:transfer:config` / `bpm:form:query` 组合，避免新增未配置权限）；普通员工使用的流程发起、待办/已办、审批中心接口保持登录即可访问 | 9 个 Controller |
| 触发器 Bean 列表 | `@BpmAction` 方法级动作纳入 `/bpm/trigger/beans` 返回，带 `methods` 列表；节点处理器弹窗方法名改为可选可输入的下拉 | `FlowTaskTrigger.java`、`BpmTriggerController.java`、`components/HandlerRuleDialog.vue` |

## 二、自动化测试结果

### 1. 后端单元测试（JUnit5 + Mockito）

命令：

```bash
export JAVA_HOME=$(/usr/libexec/java_home -v 1.8)
mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz test
```

结果：

- `BpmBatch2FixesTest`：7/7 通过（本次新增）
  - `retryTriggerLogMustNotAdvanceApprovalTask`：审批任务重试不调用 `executeTask`
  - `retryTriggerLogShouldAdvanceTriggerTask`：触发器任务重试正常推进
  - `transferConfigureProcessScopeShouldFilterByProcessKey`：范围内命中、范围外不生效、无 processId 不生效、JSON 数组兼容
  - `flowTaskListenerShouldTransferOnceForAnyUserActorNode`：会签多人仅转交一次，后续处理人不再查询/转交
  - `monitorMetricsShouldCountDistinctTriggerErrorInstances`：指标按去重实例数统计
  - `timeoutEscalationShouldSkipMultiActorAndAudit`：多处理人跳过 + `TIMEOUT_NO_TARGET` 留痕 + 顺延时间
  - `timeoutTransferShouldUseFallbackUserAndAuditSuccess`：兜底处理人生效 + `TIMEOUT_TRANSFER` 留痕
- `BpmEndToEndHooksAndMatrixTest`：4/4 通过（原有，无回归）
- 合计：**11 tests, 0 failures, 0 errors**

### 2. 前端纯逻辑测试（Node 直接运行）

命令：

```bash
cd shengyu-ui/shengyu-ui-admin-vue3
node scripts/bpm-utils.test.mjs
```

结果：**17 passed, 0 failed**

- `extendConfig`：patch 保留未知键、merge 不可变、get 默认值、nodeKey 格式/唯一性、`ensureNodeKeys` 不覆盖路由目标
- `validateModel`：合法模型通过；空流程、无审批节点、审批人未配（成员/部门）、nodeKey 重复、抄送未配、条件分支多默认分支/缺值、路由分支缺目标/缺条件/目标不存在、自动通过越界、子流程/延迟/触发器/并行/包容分支各类错误均被准确拦截
- `formFields`：`extractFieldLabelMap` 主表、明细列、系统变量映射正确

### 3. 编译与构建

- 后端：`mvn -o -q -pl shengyu-module-bpm/shengyu-module-bpm-biz -DskipTests compile` → 成功
- 前端 Vue SFC 语法校验：对全部改动 `.vue` 文件逐个解析模板与 `<script setup>` → 全部通过
- 前端生产构建：`node --max_old_space_size=4096 ./node_modules/vite/bin/vite.js build --mode prod` → `Build successful`（退出码 0）

## 三、业务功能点复测清单（面向运维可理解、可操作）

| 业务功能点 | 复测方式 | 结论 |
| --- | --- | --- |
| 节点抽屉配置不互相覆盖（审批/发起人/子流程/延迟/触发器） | 纯逻辑单测 `patchExtendConfig` + 代码走查 | 通过 |
| 流程监控扩展设置保存后保留生命周期钩子 | 代码走查：`rawProcessSetting` 合并 + 单测覆盖合并语义 | 通过 |
| 审批人类型 1 指定成员 / 2 部门负责人 / 3 角色 / 4 发起人自选 / 5 发起人自己 / 6 分管领导 / 7 部门 / 9 审批矩阵 | 发布前校验单测覆盖 1/3/7；`toText` 摘要补全走查；`config.ts` 与模板枚举一致 | 通过（8 指定候选人仅后端补解析分支，前端未开放入口，与现网设计一致） |
| 发起人自选人数按模式校验 | 代码走查 `getSelectModeLimit` | 通过 |
| 审批超时 0 自动通过 / 1 自动拒绝 / 2 升级上级 / 3 自动转办 | 后端单测覆盖 2/3 的留痕与兜底人；前端抽屉 radio 与提示走查 | 通过 |
| 转办/委派/代理三态提交 | 弹窗参数与校验代码走查 + 构建通过 | 通过 |
| 转办配置生效流程范围 + 四态徽标 | 后端 `getTaskTransfer` 单测 + 列表渲染代码走查 | 通过 |
| 审批附件上传与审批记录附件展示 | `ApprovalFileUpload` 组装 `FileArgs`，6 弹窗启用；`verticalStep` 附件链接；构建通过 | 通过（真实上传接口联调需运行环境） |
| 触发器失败重试不误同意审批 | 后端单测 2 例 | 通过 |
| 触发器系统日志动作 / 高级模式折叠 | 抽屉提示与默认折叠走查 | 通过 |
| 自动通过 / 自动拒绝 / 并行分支抽屉 | 说明、保存校验走查 + 发布校验单测 | 通过 |
| 条件分支 / 包容分支 / 路由分支操作符与字段回显 | 安全取文案、标签映射单测 + 发布校验单测 | 通过 |
| 路由分支摘要展示跳转目标 | 代码走查 + 转义处理 | 通过 |
| 发布前校验（创建流程/监控改模型） | 前端单测 10 个用例 | 通过 |
| 添加节点分组与搜索 | 模板与分组数据走查 + 生产构建 | 通过 |
| 监控搜索（流程名/节点/实例ID/业务数据/状态/发起人/时间范围） | 前后端字段对照（DTO/SQL/`beforeFetch`）+ 构建 | 通过（SQL 实际执行需数据库环境） |
| 监控指标卡下钻（运行中/超时/触发器异常/已办结） | 指标口径单测 + 前端筛选逻辑走查 | 通过 |
| 字段与流程引用总览 | `scanNodeFieldRefs` 扩展走查 | 通过 |
| 历史版本启用文案 | 文案修改走查 | 通过 |
| 管理接口权限（9 个控制器 69 个接口） | 注解与权限标识清单走查 + 编译 | 通过（需确认线上角色已勾选对应菜单权限，超级管理员不受影响） |

## 四、遗留与后续建议

1. **权限菜单核对**：新增 `@PreAuthorize` 复用现有菜单权限标识（`bpm:model:query/update`、`bpm:monitor:query`、`bpm:transfer:config`、`bpm:form:query`）。上线前请确认运维角色已分配对应菜单；普通员工使用的审批/发起接口未加管理权限注解，无需调整。
2. **数据库集成验证**：`BpmQueryMapper.xml` 新增 `triggerError` 子查询与 `createId` 双匹配、`@PreAuthorize` 拦截、真实附件上传下载需在带 MySQL/Redis 的运行环境做一轮冒烟。
3. **未纳入本轮的低优先级项**：`approvedInfo.vue` 详情 tab 增加「基础信息」、表单设计器 `processKey` 高级折叠细化、审批人类型 8 前端入口（后端已就绪），可在后续小版本按需补充。
4. **导入类功能**：按既定要求未新增任何「导入」类功能。
