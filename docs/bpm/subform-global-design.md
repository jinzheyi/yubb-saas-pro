# BPM 节点子表单（Node Sub-form）全局设计文档

> **文档定位**：基于对现有前后端全链路代码的深度调研，对标 **泛微（Weaver e-cology）** 流程表单体系，结合圣钰 SaaS BPM（FlowLong 引擎 + Everright FormEditor）现状，制定「节点子表单」的全局架构与个性化拓展设计方案。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 表单编辑器组件、字典与上传修复：[form-designer-global-design.md](./form-designer-global-design.md)

---

## 一、大厂标杆：泛微（Weaver e-cology）如何设计节点子表单

在泛微 e-cology 等成熟企业级 OA 平台中，流程审批过程中的表单能力分为三层：

1. **主表单（Process Main Form）**
   - 承载整条流程的核心业务单据（如《采购申请单》《合同审批单》），所有节点共享同一份主表数据，通过「节点字段权限（只读 / 编辑 / 必填 / 隐藏）」控制各节点可见与可改范围。
2. **节点附加子表单 / 结构化意见表单（Node Sub-form）**
   - **核心定位**：避免将所有职能部门的专属审查项全部堆砌到主表单，导致主表单字段爆炸、权限配置复杂。
   - **使用方式**：在流程设计器的某个审批节点上独立挂载一张子表单模板（如：法务节点挂《法务合规审查表》，财务节点挂《资金复核与付款核验表》）。
   - **数据隔离与留痕**：
     - 节点办理人处理该任务时，主表单与节点子表单分区展示（主表单看全局上下文，子表单填本节点专业意见）。
     - 提交后，子表单数据**与当前任务实例（`taskId` / 节点）绑定归档**，在流转记录（审批历史）中以结构化卡片或展开详情形式只读回溯；若同一节点被驳回重审或多人会签，每次办理均保留独立快照。
   - **数据回写与分支驱动（进阶）**：允许配置子表单中的特定字段（如“法务风险等级=高”）在节点通过后**同步回写至主流程变量或主表单指定字段**，用于驱动后续条件分支路由。

---

## 二、现有前后端全链路调研记录

### 2.1 全链路现状图

```mermaid
flowchart LR
    A["1. 设计态: approver.vue<br/>选择子表单 -> form.actionUrl<br/>序列化为 'templateId:templateName'"] --> B["2. 模型持久化: bpm_process<br/>modelContent JSON -> NodeModel.actionUrl"]
    B --> C["3. 运行任务创建: TaskServiceImpl<br/>写入 BpmTask.actionUrl<br/>归档写入 BpmHisTask.actionUrl"]
    C --> D["4. 详情下发: BpmProcessTaskServiceImpl<br/>TaskApprovalVO.setActionUrl"]
    D -. "5. 运行态断点 (前端未消费)" .-> E["approvalDetailItem.vue / consentOrRefuseDialog.vue<br/>仅渲染主表单 + extendConfig.formConfig<br/>未加载、未校验、未提交 actionUrl 子表单"]
```

### 2.2 前端现状精确盘点

| 层级 | 文件路径 | 当前实现详情 | 存在问题 |
| :--- | :--- | :--- | :--- |
| **设计态-节点配置** | `shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow/nodes/approver.vue` | 「表单权限」页签（L194-L206）提供「添加子表单 -> 选择子表单」（`selectHandle(5, form.actionUrl)`），保存时序列化为 `${id}:${name}` 存入 `actionUrl`（L471-L476）。 | 1. 仅支持单选 1 个模板且字段名沿用 `actionUrl`，语义不清晰；<br/>2. 下方「表单权限」表格展示的是主表单字段，与「添加子表单」混在同一个 `el-form` 中无分区说明，易让配置者误以为在配子表单字段权限。 |
| **设计态-子表单预览** | `shengyu-ui-admin-vue3/src/components/flowComponents/scWorkflow/nodes/formDetail.vue` | 通过 `formTemplate.formTemplateDetailApi(templateId)` 获取模板结构并用 `er-form-preview` 渲染。 | 仅用于设计态预览，未封装为可在运行态复用（支持传值、只读回显、校验取数）的通用组件。 |
| **运行态-审批详情** | `shengyu-ui-admin-vue3/src/views/bpm/approve/components/approvalDetailItem.vue` | L480-L511 仅处理主表单（`dyVueComponentRef` 或 `EReditorRef`）的取值与校验；L614-L645 仅消费 `data.formConfig` 控制主表单字段权限。 | **完全未读取 `actionUrl`**，待办人打开审批页时看不到节点子表单；审批记录时间轴也无法展示历史节点提交的子表单数据。 |
| **运行态-同意/驳回弹窗** | `shengyu-ui-admin-vue3/src/views/bpm/approve/components/consentOrRefuseDialog.vue` | L295-L323 汇总 `props.formData` 与审批意见 `form`，调用 `processConsentTaskApi` 等接口。 | 提交载荷中不包含节点子表单数据字段。 |

### 2.3 后端现状精确盘点

| 层级 | 文件路径 | 当前实现详情 | 存在问题 |
| :--- | :--- | :--- | :--- |
| **引擎核心模型** | `shengyu-core/.../model/NodeModel.java` (L81) | 定义 `private String actionUrl;` 并在节点克隆时透传。 | 仅保留字符串字段，无子表单配置结构（如是否必填、回写映射规则）。 |
| **引擎任务实体** | `shengyu-core/.../entity/BpmTask.java` (L51)<br/>`shengyu-core/.../entity/BpmHisTask.java` (L83) | `TaskServiceImpl.java` (L1698) 创建任务时将 `nodeModel.getActionUrl()` 写入 `BpmTask.actionUrl`，归档时复制到 `BpmHisTask.actionUrl`。 | 表中**无字段存储该节点实际填写的子表单数据**（`variable` 仅存少量审批/系统参数，未规范承载子表单结构与值）。 |
| **业务详情接口** | `shengyu-module-bpm-biz/.../service/impl/BpmProcessTaskServiceImpl.java` (L530) | `vo.setActionUrl(nodeModel.getActionUrl())` 下发给前端。 | 未下发子表单模板结构或已填历史快照；审批记录列表接口也未返回各历史节点已提交的子表单快照。 |
| **业务审批提交** | `shengyu-module-bpm-biz/.../service/impl/BpmProcessTaskServiceImpl.java` (L1013) | 调用 `flowLongEngine.executeTask(dto.getTaskId(), ..., dto.getArgs(), isMonitor)`。 | 未接收 `nodeSubFormData` 参数，也未在任务归档时落库子表单数据快照及触发变量回写。 |

---

## 三、个性化拓展全局设计

遵循**「泛微标杆能力 + 圣钰现有 `actionUrl` / `Everright FormEditor` / `FlowLong` 架构平滑演进」**原则，设计如下：

### 3.1 总体架构与数据流

```mermaid
flowchart TB
    subgraph Design["设计态 (approver.vue)"]
        D1["主表单字段权限区<br/>extendConfig.formConfig"]
        D2["节点附加子表单区<br/>actionUrl (templateId:name)<br/>+ extendConfig.subFormConfig (必填/位置/变量回写映射)"]
    end

    subgraph Runtime["运行态 (approvalDetailItem.vue + BpmProcessTaskServiceImpl)"]
        R1["打开待办详情: 解析 task.actionUrl<br/>拉取/下发子表单模板 schema"]
        R2["待办人填写主表单(按权限) + 节点子表单"]
        R3["点击同意/提交: 校验子表单 -> 提交 nodeSubFormData"]
        R4["后端落库: 写入历史任务子表单快照<br/>+ 按配置回写关键字段至 instance args"]
    end

    subgraph History["审计与回溯 (approvedContent.vue / 流转记录)"]
        H1["审批记录节点卡片展示「查看节点表单」<br/>只读渲染当次提交的子表单快照"]
    end

    Design --> Runtime --> History
```

### 3.2 数据结构设计（兼容现有 `actionUrl`）

1. **模型节点配置（兼容旧数据，向后平滑扩展）**
   - 保留 `NodeModel.actionUrl`（格式 `${templateId}:${templateName}`），确保历史已发布流程模型 100% 兼容。
   - 在 `NodeModel.extendConfig` 中扩展 `subFormConfig` 对象：
     ```json
     {
       "formConfig": [ ... ],
       "subFormConfig": {
         "templateId": "123456",
         "templateName": "法务合规审查表",
         "requiredOnAgree": true,
         "displayPosition": "belowMainForm",
         "writeBackMappings": [
           { "subFieldId": "risk_level", "targetType": "var", "targetKey": "legalRiskLevel" }
         ]
       }
     }
     ```
2. **运行时与历史数据存储**
   - 新增/扩展任务历史子表单存储结构（建议在 `sy_bpm_his_task` 扩展 `sub_form_data` LONGTEXT 字段，或独立表 `sy_bpm_task_sub_form` 存储 `id, tenant_id, instance_id, task_id, node_key, template_id, form_structure_snapshot, form_data_json, creator, create_time`）：
     - **推荐独立存储或快照字段**：同时保存当时的 `form_structure_snapshot`（模板 JSON 快照）与 `form_data_json`（填报值）。
     - **原因**：符合泛微审计规范——即使未来管理员修改了表单模板，历史审批节点中已提交的子表单仍能按当时模板结构精确还原，不丢字段、不错位。

### 3.3 前后端接口契约设计

1. **任务详情接口（`TaskApprovalVO` 扩展）**
   - 保留 `actionUrl`；新增 `subFormTemplateId`、`subFormConfig`、`subFormContent`（子表单结构 JSON，减少前端二次请求瀑布流）。
2. **审批办理提交接口（`TaskConsentDTO` / `ApprovalSubmitDTO` 扩展）**
   - 新增 `nodeSubFormData`（`Map<String, Object>` 或 JSON 字符串）：前端在 `approvalDetailItem.vue` 点击「同意」时，先对节点子表单执行 `ERSubFormRef.value.validate()`（仅当 `requiredOnAgree` 或节点配置了子表单时校验），通过后将 `nodeSubFormData` 随审批提交请求一并传给后端。
   - 后端校验：若节点配置了子表单且 `requiredOnAgree = true`，校验 `nodeSubFormData` 非空；落库节点子表单快照；若配置了 `writeBackMappings`，将对应字段值写入流程实例 `args`（`execution.getArgs()` / `bpm_instance.variable`），供后续网关条件判断使用。
3. **审批记录与历史回溯接口**
   - 审批记录列表 VO（`FlowHistoryRecordVO`）增加 `hasSubForm`、`subFormSnapshot`（包含模板结构与提交值），前端在流转记录中展示「附：节点表单」标签，点击即可在抽屉/弹窗内以只读 `er-form-preview` 查看。

### 3.4 前端交互与视觉设计规范

1. **设计态（`approver.vue` 表单权限 Tab 重构）**
   - 将当前混杂的「表单权限」Tab 明确拆分为两个卡片区块：
     - **区块一：节点附加子表单**（选择子表单模板、预览、开关「同意时必须填写」、配置「字段回写至流程变量」）。
     - **区块二：主表单字段权限**（保留现有只读/编辑/隐藏表格，并增加明确标题说明）。
2. **运行态（`approvalDetailItem.vue`）**
   - **主/子表单视觉分区**：主表单卡片下方渲染独立的「节点补充表单（{templateName}）」卡片（使用我们在全局 UI 规范中统一的 `14px` 圆角、浅底表头与左对齐排版）。
   - **权限隔离**：仅当当前用户为该任务待办办理人（`isAllowTask` 且存在 `taskId`）时展示并允许编辑提交；抄送/查看/已办状态下不展示空白待填子表单，仅在审批记录中展示已提交的历史快照。

---

## 四、分阶段实施规划与验收标准

- **Phase 1（P0 闭环可用）**：打通运行态渲染、校验、提交落库与审批记录只读回溯；优化 `approver.vue` 表单权限 Tab 分区提示。
- **Phase 2（P1 数据驱动）**：实现 `writeBackMappings` 子表单字段回写主流程变量，支持驱动后续条件分支路由。
- **Phase 3（P2 增强）**：支持同一节点挂载多张子表单、节点表单打印模板适配。
