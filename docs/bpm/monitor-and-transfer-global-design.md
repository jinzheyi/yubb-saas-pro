# BPM「流程监控」与「转办（审批代理）配置」全链路调研及全局设计文档

> **文档定位**：针对工作流运维治理与个人代办两大关键模块——「流程监控（`bpm/flow/processMonitor`）」与「转办配置（`bpm/flow/transferConfigure`）」，完成前后端全链路源码调研；对标 **泛微（Weaver e-cology）** 的流程干预台与代理机制，梳理现存断点、Bug 与功能缺失，给出企业级升级方案。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 监控点击进入详情页的运维态权限矩阵：[process-detail-global-design.md](./process-detail-global-design.md)
> - 监控放行延迟节点 / 重试失败触发器：[delay-and-route-global-design.md](./delay-and-route-global-design.md)、[trigger-global-design.md](./trigger-global-design.md)

---

## 第一部分：流程监控（`src/views/bpm/flow/processMonitor`）

### 1.1 现有全链路现状与缺陷清单

- **后端现状（`ProcessInstanceMonitorController.java`）**：已暴露 12 个运维接口，包括 `/page`、`/variable/{instanceId}`、`/destroy`（作废）、`/remove`（删除）、`/terminate/{instanceId}`（强行终止）、`/resume/{instanceId}`（唤醒）、`/updateProcessForm`、`/transfer`（转交）、`/jump`（跳转）、`/approved-nodes/{instanceId}`、`/updateProcessModel`、`/carbon-copy`。
- **前端现状（`processMonitor/index.vue`）**：仅接入了 4 个操作按钮（`流程修改`、`抄送`、`转交`、`跳转`），且存在明显断层与 Bug：

| 缺陷项 | 源码依据 / 现象 | 影响 |
| :--- | :--- | :--- |
| **大量后端运维接口前端未接入** | `processMonitor/index.vue` L215-236 | **作废、强制终止、唤醒、查看/编辑流程变量、删除实例、查看实例详情**全部缺失，运维遇到异常单据无法在页面干预。 |
| **监控「转交」传参 Bug** | `processMonitor/index.vue` L197-200 | `onDeliverTo` 未赋值 `itemInstanceId`，且把 `record.taskActorList`（参与者对象数组）直接当成 `:taskIdList` 传给 `DeliverToReviewDialog`，导致监控台转交异常。 |
| **缺少实例详情穿透与异常节点干预** | 表格行无「详情」入口 | 运维无法直接从监控台打开「流程详情页（运维态）」查看表单、流程图与审批记录，也无法对卡住的「延迟等待」「失败触发器」执行放行/重试。 |
| **缺少批量运维与超时/异常筛选** | `data.ts` 仅支持名称、节点、ID、业务数据、状态 | 无法筛选「超时待办」「触发器异常」「含子流程实例」，也不支持批量作废/批量转交。 |

### 1.2 大厂（泛微）流程监控设计范式 & 升级方案

1. **全生命周期干预工具箱（补齐前后端对齐）**
   - 表格行操作区收拢为：「详情」「流程修改（改表单/改后续审批人）」「节点干预（转交 / 跳转 / 放行延迟 / 重试触发器）」「更多（抄送 / 催办 / 唤醒 / 终止 / 作废 / 删除）」。
   - 修复 `onDeliverTo` 传参 Bug，正确传递 `instanceId` 与 `record.taskId`。
2. **监控视角详情穿透**
   - 点击「流程ID / 流程名称 / 详情」直接打开「流程详情页（运维监控模式 `isMonitor=true`）」，支持查看流程实时变量 JSON、主子流程拓扑、触发器执行日志，并可直接进行节点跳转/重选审批人。
3. **异常与超时治理看板**
   - 顶部增加轻量监控指标条：「运行中」「已超时」「触发器异常」「今日完结」，点击指标一键过滤异常单据，助力运维快速排障。

---

## 第二部分：转办配置 / 审批代理（`src/views/bpm/flow/transferConfigure`）

### 2.1 现有全链路现状与缺陷清单

- **后端（`TransferConfigureController.java` & `BpmTransferConfigureServiceImpl.java`）**：
  - 既有管理员 CRUD 接口（`/page`、`/create`、`/update`、`/delete`、`/toggle-enable`），也预留了个人自助接口（`/my`、`/save`）。
- **前端（`transferConfigure/index.vue` & `data.ts`）**：
  - 仅实现了管理员视角的 CRUD 列表（字段仅包含：`userId` 转交人、`transferId` 代理人、`beginTime`、`endTime`、`enable`）。

| 缺陷项 | 源码依据 / 现象 | 影响 |
| :--- | :--- | :--- |
| **普通员工无自助入口** | 仅挂在工作流后台菜单，`/my`、`/save` 未接入个人入口 | 员工出差/休假时无法自己设置审批代理，必须找管理员代配。 |
| **不支持按流程范围代理** | `data.ts` 仅全局一对一指定代理人 | 无法实现“请假/行政类转给 A，财务报销转给 B”的精细化代理。 |
| **缺少代理环路与冲突校验** | 后端未校验 `A -> A` 或 `A -> B -> A` 闭环，以及同一时间段规则重叠 | 配置成环可能导致任务分配死循环或找不到最终审批人。 |
| **存量待办与代理痕迹缺失** | 仅对新任务生效还是包含存量待办不明确；历史记录缺少“代审”标识 | 员工开启代理后发现之前已经到手的待办没转走；审计时分不清是本人审还是代理人代审。 |

### 2.2 大厂（泛微）审批代理设计范式 & 升级方案

1. **双入口联动（后台全局管理 + 个人自助设置）**
   - **后台「转办配置」**：保留管理员为离职/长期休假人员统一配置与审计；
   - **个人自助「我的审批代理」**：在「发起申请 / 待我审批」工作台右上角及个人中心提供「代理设置」入口（对接 `/bpm/transfer-configure/my` 与 `/save`），员工一键设置出差代理时段。
2. **精细化代理规则扩展**
   - **代理范围（`processScope`）**：支持「全部流程」或「指定流程/分类」；
   - **存量待办处理开关（`transferExistingTasks`）**：开启后，代理生效时自动将当前用户已有的待办任务一并转交给代理人；
   - **防自环/防循环校验**：后端保存前检测 `userId != transferId` 并做图环路检测（最多允许 1 跳或禁止链式套娃）。
3. **代理留痕（审计合规）**
   - 审批记录中明确展示：`{代理人}（代 {原审批人} 审批）`，满足企业内控审计要求。
