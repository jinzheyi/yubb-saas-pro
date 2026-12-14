# BPM 子流程（Sub-process / CallProcess）全局设计文档

> **文档定位**：基于对现有前后端全链路代码的深度调研，对标 **泛微（Weaver e-cology）** 主子流程体系，结合圣钰 SaaS BPM（FlowLong 引擎 + `scWorkflow` 设计器）现状，制定「子流程节点」的全局架构与个性化拓展设计方案。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - `child` 子流程创建入口与 `type=child` 闭环：[process-creation-entry-global-design.md](./process-creation-entry-global-design.md)

---

## 一、大厂标杆：泛微（Weaver e-cology）如何设计子流程

在泛微 e-cology 中，「子流程（Sub-process）」是支撑复杂跨部门协同与模块化流程治理的核心能力，主要涵盖四大核心机制：

1. **流程模块化复用（主流程引用子流程）**
   - 将高频通用的审批链路（如《用印申请》《法务合同审查》《财务付款复核》）独立建模为「子流程」，多个主流程通过子流程节点直接引用，实现一处维护、多处复用。
2. **同步与异步触发模式**
   - **同步子流程**：主流程到达子流程节点后挂起等待，直到子流程全部流转结束，主流程才自动唤醒并进入下一节点。
   - **异步子流程**：触发子流程后主流程不等待，立即向下流转；常用于并行派发独立跟进事项（如入职主流程异步触发 IT 领用、行政工位准备）。
3. **主子表单数据映射与回写（Data Mapping）**
   - **触发入参映射**：主流程启动子流程时，把主表字段（或常量/系统变量）按映射关系写入子流程表单（如主表 `contract_amount` -> 子表 `audit_amount`）。
   - **结束回写映射**：子流程审批结束后，将子流程产生的关键结论或字段（如 `legal_opinion`、`seal_no`）回写到主流程表单或主流程变量。
4. **多实例子流程（Dynamic Multi-instance Sub-process）**
   - 根据主表单的**明细表行数**或**多选人员/部门字段**，动态拆分成 N 个并行或串行的子流程实例（例如一张采购申请包含 3 个部门明细，自动发起 3 条部门审批子流程，全部结束后汇总回到主流程）。
5. **主子流程穿透查看与生命周期联动**
   - 在主流程审批详情和流程图中，可直接看到关联子流程的实时状态并一键穿透查看子流程表单与审批记录（子流程中也可反向跳转回主流程）。
   - 支持配置主流程撤销/作废时是否级联终止子流程，以及子流程被拒绝/退回时对主流程的影响策略。

---

## 二、现有前后端全链路调研记录

### 2.1 全链路现状图

```mermaid
flowchart TD
    D1["设计态: subProcess.vue<br/>1. 搜索选择子流程 -> callProcess = 'id:name'<br/>2. 勾选异步执行 -> callAsync<br/>3. 存在问题: 无子流程创建入口, 预览跳 /flow_create/child (404)"] --> E1
    E1["引擎触发: TaskServiceImpl (L1530-L1582)<br/>1. 解析 callProcess 查找 BpmProcess<br/>2. startProcessInstance 设置 parentInstanceId<br/>3. 透传父流程 execution.args (无字段映射)<br/>4. 归档 BpmHisTask + 推送 callProcess 事件(type=22)"] --> E2
    E2{"callAsync?"}
    E2 -- "false (同步)" --> E3["父流程暂停; 子流程结束后 RuntimeServiceImpl (L154-L163)<br/>调用 endCallProcessTask + restartProcessInstance 唤醒父流程"]
    E2 -- "true (异步)" --> E4["父流程继续执行 nextNode()<br/>父流程到达 End 时 Execution.endInstance 检查 existActiveSubProcess"]
    E3 -. "运行态断点" .-> U1["approvalDetailItem.vue / 流程监控<br/>无父子实例关联列表与穿透查看 UI"]
```

### 2.2 前端现状精确盘点

| 层级 | 文件路径 | 当前实现详情 | 存在问题 |
| :--- | :--- | :--- | :--- |
| **流程分类与创建入口** | `shengyu-ui-admin-vue3/src/views/bpm/flow/group/index.vue`<br/>`shengyu-ui-admin-vue3/src/views/bpm/flow/create/index.vue` | `group/index.vue` 仅提供「创建业务审批」（`type=business`）；`create/index.vue`（L217）硬编码 `flowStore.setProcessType('main')`。 | **无法从 UI 创建 `processType='child'` 的子流程**，导致 `subProcess.vue` 下拉接口 `/bpm/process/list-child-top10` 在新租户下无可选子流程。 |
| **设计态-子流程节点** | `shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow/nodes/subProcess.vue` | 支持远程搜索子流程、设置 `callAsync`（异步执行）、配置主表单字段权限，保存为 `callProcess: "${id}:${name}"`。 | 1. **预览路由失效**：`openViewEv()`（L245）跳转 `/flow_create/child?id=${id}`，与当前路由 `/bpm/create` 不匹配；<br/>2. 缺少「主子表单字段映射（入参/回写）」与「主子联动策略」配置 UI。 |
| **运行态-审批详情** | `shengyu-ui-admin-vue3/src/views/bpm/approve/components/approvalDetailItem.vue` | 仅展示当前流程实例的表单、流程图与审批记录。 | **无法查看关联的子流程实例或父流程实例**，子流程节点在流转图中无法点击穿透。 |

### 2.3 后端现状精确盘点

| 层级 | 文件路径 | 当前实现详情 | 存在问题 |
| :--- | :--- | :--- | :--- |
| **引擎-触发子流程** | `shengyu-core/.../impl/TaskServiceImpl.java` (L1530-L1582) | 解析 `nodeModel.getCallProcess()` 启动子流程，设置 `parentInstanceId` 与 `InstancePriority.async`（若异步），透传 `execution.getArgs()`，写入历史任务并发布 `TaskEventType.callProcess`。 | 1. 仅支持启动**单实例**子流程，不支持按明细表/人员列表拆分多实例；<br/>2. 仅原样透传 `execution.getArgs()`，若父子表单字段 ID 不同则无法自动填充子流程表单。 |
| **引擎-子流程结束唤醒** | `shengyu-core/.../impl/RuntimeServiceImpl.java` (L154-L163) | 子流程结束时，调用 `taskService.endCallProcessTask(...)` 完成调用历史记录，并通过 `execution.restartProcessInstance(...)` 唤醒父流程。 | 1. 唤醒父流程时未执行「子流程数据回写父流程」；<br/>2. 若父流程存在多个并行异步子流程，唤醒与结束保护边界需严格验证。 |
| **引擎-撤回/拒绝限制** | `shengyu-core/.../impl/RuntimeServiceImpl.java` (L250-L253)<br/>`shengyu-core/.../core/BpmEngineImpl.java` (L298-L301) | `RuntimeServiceImpl` 对 `parentInstanceId != null` 的撤回直接抛出 `"Sub processes are not allowed"`；`BpmEngineImpl` 对父节点为 `callProcess` 的驳回做了保护跳转。 | 缺乏可配置的主子流程级联策略（如：父流程作废时是否级联作废运行中子流程、子流程被拒绝时主流程如何处理）。 |
| **业务层接口** | `shengyu-module-bpm-biz/.../controller/admin/ProcessController.java` (L63) | 提供 `/bpm/process/list-child-top10` 查询子流程模板列表。 | 缺少「根据 `instanceId` 查询子流程实例列表及父流程信息」的运行态穿透接口。 |

---

## 三、个性化拓展全局设计

遵循**「泛微标杆能力 + 圣钰 FlowLong 引擎现有 `parentInstanceId` 机制平滑增强」**原则，设计如下：

### 3.1 设计态闭环与交互升级

1. **补齐子流程建模入口与路由**
   - 在 `flow/group/index.vue` 工具栏增加「创建子流程」按钮（或下拉菜单「创建主流程 / 创建子流程」），跳转 `/bpm/create?type=child`。
   - `create/index.vue` 根据 `route.query.type` 动态设置 `flowStore.setProcessType(...)`（`child` / `business` / `main`），使 `processType='child'` 的模型可正常创建、发布并在 `list-child-top10` 中被检索。
   - 修复 `subProcess.vue` 中 `openViewEv()` 跳转路径为 `/bpm/create?type=child&view=1&id=${id}`。

2. **升级 `subProcess.vue` 节点抽屉配置结构**
   在现有「设置子流程」「表单设置」基础上，扩展为 3 个清晰配置区（存入 `NodeModel.extendConfig.subProcessConfig`）：
   - **基础与触发模式**：
     - 选择子流程模板（`callProcess`）
     - 执行模式：同步等待（默认）/ 异步并行（`callAsync`）
     - 触发实例模式（Phase 2）：单实例（默认）/ 多实例（按指定多选人员或明细表行数拆分，并行/串行）
   - **数据映射（Data Mapping）**：
     - `inputMappings`（主流程 -> 子流程）：`[{ sourceFieldId, targetFieldId, defaultValue }]`，支持「父表单字段 -> 子表单字段」以及「系统变量（发起人/部门/单号）-> 子表单字段」。
     - `outputMappings`（子流程 -> 主流程，仅同步模式生效）：`[{ sourceFieldId, targetFieldId }]`，子流程通过结束时回写主表单或主流程变量。
   - **生命周期联动策略**：
     - `onParentRevoke`：父流程撤销/作废时，级联终止运行中的子流程（默认开启）或保持独立。
     - `onChildReject`：子流程被拒绝/终止时，是「终止父流程」「驳回至父流程指定节点」还是「仅记录结果并继续父流程」。

### 3.2 引擎态与业务层数据流设计

```mermaid
sequenceDiagram
    participant Parent as 父流程实例
    participant Engine as FlowLong Engine
    participant Biz as BpmProcessTaskService
    participant Child as 子流程实例

    Parent->>Engine: 执行到 callProcess 节点
    Engine->>Biz: 读取 extendConfig.subProcessConfig
    Biz->>Biz: 按 inputMappings 转换父表单数据 -> 子表单初始数据(processForm + args)
    Engine->>Child: startProcessInstance(parentInstanceId = Parent.id)
    Note over Child: 子流程独立流转审批
    Child->>Engine: 子流程审批结束 (RuntimeServiceImpl.endInstance)
    Engine->>Biz: 触发子流程结束回调
    Biz->>Biz: 按 outputMappings 将子表单结果回写 Parent.processForm & args
    Engine->>Parent: restartProcessInstance 唤醒父流程进入下一节点
```

1. **入参映射与子表单初始化（解决当前只传 `args` 不渲染子表单的问题）**
   - 当子流程有自己的独立表单（`flwProcess.processForm`）时，仅透传父流程 `args` 无法让子流程前端自动填值。
   - 需在业务层拦截子流程启动（或扩展 `TaskServiceImpl` 回调/监听器），根据 `inputMappings` 构造子流程的初始 `formData` 并写入子流程实例的 `processForm` / `variable`，确保打开子流程待办时字段已自动带入。
2. **回写映射**
   - 同步子流程正常结束（`InstanceState.complete`）时，根据 `outputMappings` 更新父流程实例的 `variable` 与 `processForm` 中的 `formData`，再唤醒父流程下一节点（使后续条件分支可直接基于子流程结果进行判断）。

### 3.3 运行态主子流程穿透查看设计

1. **后端接口扩展**
   - 在 `TaskApprovalVO`（或新增 `/bpm/instance/sub-processes?instanceId=xxx`）中返回：
     - `parentInstance`（若当前为子流程，返回父流程 `instanceId`、`processName`、`instanceNo`）
     - `subInstances`（若当前为主流程，返回关联的子流程实例列表：含 `instanceId`、`nodeKey`、`processName`、`instanceState`、当前办理人、创建时间）
2. **前端界面展示**
   - **父流程视角**：
     - 在 `approvalDetailItem.vue` 顶部或流程卡片区展示关联子流程状态条；
     - 在流程图（`scWorkflow` 只读态）的「子流程节点」上展示实时状态徽标，点击节点弹出/跳转对应子流程实例详情抽屉，实时查看子流程表单与审批进度。
   - **子流程视角**：
     - 在子流程详情页顶部展示「来自主流程：{父流程名称}（点击查看主流程）」，支持一键溯源跳转回主流程单据。

---

## 四、分阶段实施规划与验收标准

| 阶段 | 核心交付物 | 验收标准 |
| :--- | :--- | :--- |
| **Phase 1（P0 闭环可用）** | 1. 增加「创建子流程」入口并支持 `type=child`；<br/>2. 修复 `subProcess.vue` 预览路由；<br/>3. 后端提供父子实例关联查询接口，前端实现审批详情与流程图上的主子流程穿透查看。 | 可在后台新建并发布子流程、在主流程中挂载并正常预览；发起主流程触发子流程后，可在主流程详情中一键点开查看子流程进度。 |
| **Phase 2（P1 数据互通与联动）** | 1. `subProcess.vue` 增加「主子字段入参/回写映射」与「生命周期联动策略」配置；<br/>2. 后端在子流程启动/结束时执行表单字段映射与回写；<br/>3. 完善父流程撤销/作废级联终止子流程、子流程拒绝联动策略。 | 父表字段可自动带入不同字段名的子表单；同步子流程审批结论可回写主表单并驱动后续条件分支。 |
| **Phase 3（P2 企业级多实例）** | 1. 引擎支持按主表单明细表行或指定人员列表动态裂变多实例子流程（并行/串行）；<br/>2. 主流程详情支持按子流程实例列表聚合展示每个分支实例的办理进度。 | 主表选择 3 个部门或填写 3 行明细时，自动发起 3 个独立子流程实例并汇总等待全部完成后继续主流程。 |
