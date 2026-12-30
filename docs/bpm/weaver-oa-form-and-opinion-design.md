# 圣钰 BPM 引擎增强：公文表格表单、电子签章与泛微风格流转意见全链路调研与设计文档（v2.0）

> **文档定位**：基于 `shengyu-core`（`shengyu-spring-boot-starter-bpm`）、`yubb-saas-pro`（`shengyu-module-bpm-biz`）、`shengyu-ui-admin-vue3`（`formEditor` + `views/bpm`）及 `shengyu-ui-admin-flutter`（`lib/features/bpm`）真实源码，设计一套**完全通用、零业务硬编码、元数据驱动**的 BPM 引擎增强能力，使平台能够通过配置化方式支撑「传统 OA 公文表格表单 + 动态明细表行级联动 + 表单内嵌审批意见区 + 个人电子签章 + 泛微风格流转意见」全业务闭环。
>
> **实施红线（硬性约束）**：
> 1. **零业务写死原则**：所有能力均沉淀为通用流程引擎与表单设计器能力，**严禁为「请假」等特定业务在引擎、前端组件或审批页中硬编码专属分支逻辑**；请休假仅作为最终配置装配的标杆演示场景。
> 2. **数据严格脱敏原则**：任何设计示例、单元测试、演示 SQL 脚本均使用 100% 虚构的演示组织与人物数据（如「星辰科技有限公司」），严禁出现任何真实企业/人员/事由信息。
> 3. **无历史包袱原则**：目标演示/生产环境无存量历史数据，直接采用最简洁干净的数据结构与现代默认体验，不做冗余的历史兼容补丁。

---

## 一、核心结论（Executive Summary）

### 1.1 总体评估
当前项目的 BPM 流程引擎底座**已经具备约 75% 的核心流转能力**（圣钰 BPM 内核 + 动态数据源中心 + Web Worker JS 增强沙箱 + 审批矩阵 + 工作日历 + 节点多子表单 + 套打模板 + 触发器/生命周期钩子 + Flutter 移动端）。
要通过**纯配置化方式**实现传统 OA 标杆级的「公文表格表单 + 动态明细表 + 表单内嵌审批签字块 + 个人电子签章 + 泛微风格流转意见」，需在引擎层、业务层与前端补齐 **6 大通用能力模块**。

### 1.2 全链路能力满足度矩阵

| 通用能力维度 | 当前项目源码现状 | 满足度 | 结论与改造方向 |
| :--- | :--- | :---: | :--- |
| **1. 流程引擎核心流转**（多级审批、条件跳过、自动抄送、发起人确认、归档） | 圣钰 BPM 引擎已完整支持条件分支、审批矩阵、抄送、`forceArchive`、多端待办与 IM 通知 | **95%** | **已满足**。末尾增加一个“审批人=发起人本人”的确认节点即可自然实现「申请人确认 -> 归档」。 |
| **2. 公文/纸质表格风格表单** | `TableLayout.jsx` 已有 `colspan/rowspan` 合并单元格和列宽拖拽，但样式仅 `outline: 1px dashed #ddd`，缺少居中公文标题、实线黑框、单元格背景/对齐及只读无框态；`ItemDrawer.vue` 固定 7:5 窄栏会挤压宽表 | **55%** | **需增强（P0）**。新增 `formTheme: 'paper'` 公文主题、`TableLayout` 边框/对齐属性、`ItemDrawer` 宽表自适应布局。 |
| **3. 发起人系统上下文自动带出** | `SystemField/pc.vue` 已支持 `userName`、`deptName`、`currentDate`、`currentDateTime` | **75%** | **需补齐（P0）**。新增 `postName`（岗位）、`employeeNo`（工号）、`mobile`（手机号）及无输入框边框的纯文本渲染模式。 |
| **4. 表格化明细表与行级动态联动** | `SubformLayout.jsx` 当前是**纵向卡片流**；`use-form-enhance.ts` 的 Web Worker 沙箱仅支持主表顶层字段；`Time` 控件缺 `HH:mm` 格式 | **45%** | **需重构增强（P0）**。`SubformLayout` 新增 `displayMode: 'table'`（复选框/批删/复制行/对齐红字合计/分页）；`use-form-enhance.ts` 扩展行级事件与动态控件形态切换（如同一列按行在 `HH:mm` 时间选择与 `上午/下午` 下拉间动态切换）。 |
| **5. 表单内嵌「节点审批意见」控件** | **完全缺失**（`formEditor` 27 个组件中无节点意见组件） | **0%** | **核心新建（P0）**。新增 `ApprovalOpinion` 通用组件，可拖入表格任意单元格并绑定节点 Key/名称，发起态只读留白，审批/归档/打印态自动回填意见正文、审批附件、手写签名图与审批日期。 |
| **6. 个人电子签章库与审批签章** | 仅表单中有临时 `Signature` 画板；`FlowApprovalContent` 与 `consentOrRefuseDialog.vue` 无签章字段，无个人签章管理 | **15%** | **核心新建（P0）**。新建 `sy_bpm_user_signature` 表与个人签章管理，节点配置签章策略，审批弹窗自动带出默认签章或临时手写，随审批记录永久归档。 |
| **7. 泛微风格「流转意见」与详情页** | `FlowApprovalContent` 与 `FlowTaskListener` 缺**操作人部门**、**下一步接收人**、**手写签名**；`verticalStep.vue` 缺头像+部门+签名图+接收人+「流转意见/与我相关」切换；详情页缺「流程状态」「相关资源」Tab | **50%** | **核心升级（P1）**。扩展 Core `FlowApprovalContent` 与 `FlowTypeConverter`，`FlowTaskListener` 自动落库部门与同事务回填接收人，前端提供泛微双栏流转意见视图与 Tab 聚合。 |

---

## 二、二次源码深挖核查清单（防落地返工的关键锚点）

在深入核查前后端源码后，额外确认了 **5 处极易遗漏的关键实现细节**：

1. **`FlowTypeConverter.java` 手动逐字段映射**：
   - 位置：`shengyu-core/shengyu-spring-boot-starter-bpm/.../core/core/FlowTypeConverter.java`
   - 现状：`toFlowApprovalContent()` 与 `toApprovalContent()` 采用手动逐字段 `set` 拷贝（而非 BeanUtil），且当前遗漏了 `nodeRoleList`。扩展 `signatureUrl`、`operatorDeptName`、`operatorAvatar`、`receivers` 时**必须同步更新该转换器**。
2. **`ItemDrawer.vue` 宽表格挤压问题**：
   - 位置：`shengyu-ui-admin-vue3/src/views/bpm/approve/launch/ItemDrawer.vue`（L31-L37）
   - 现状：抽屉默认 `size="80%"`，内部左右固定 `lg:col-span-7`（表单）+ `lg:col-span-5`（流程预览），9 列左右的公文表格会被严重挤压换行。
   - 方案：当表单 `config.pc.formTheme === 'paper'` 时，发起抽屉自动拓宽为 `size="92%"` 且表单区占满主体（右侧流程预览改为可折叠侧边抽屉或顶部/底部紧凑预览栏）。
3. **时间控件缺少 `HH:mm` 格式**：
   - 位置：`formEditor/components/Panels/Config/components/PropsPanel.vue`（L74-L86）与 `formEditor/preview.vue`（L82-L84）
   - 现状：`time` 类型仅提供 `HH:mm:ss` 与 `HH时mm分ss秒`。需补齐 `HH:mm` 选项，同时保留原有格式。
4. **`BpmDataSourceExecutor` 安全白名单契约**：
   - 位置：`shengyu-core/shengyu-spring-boot-starter-bpm/.../core/datasource/BpmDataSourceExecutor.java`
   - 现状：`SPRING_BEAN` 类型数据源仅放行带 `@BpmAction` 注解的方法或白名单 Bean。因此新增的通用「工作日历工时/天数计算器」及「演示假期余额查询器」必须以标准 `@BpmAction` 注解暴露，并在 `sy_bpm_datasource` 中通过可视化配置注册，供任意表单按 `dsCode` 调用。
5. **表结构严格对齐 `TenantBaseDO` 审计字段**：
   - 参照 `sql/mysql/shengyu-saas.sql` 中 `sy_bpm_datasource`、`sy_bpm_form_template` 规范，新表 `sy_bpm_user_signature` 需包含完整的 `tenant_id`、`creator`、`creator_name`、`create_time`、`updater`、`updater_name`、`update_time`、`deleted`。

---

## 三、通用引擎 6 大核心模块详细设计

```mermaid
flowchart TB
    subgraph FE["表单设计器通用增强 (formEditor)"]
        M1["模块1: 公文表格主题 (formTheme='paper')<br/>TableLayout实线/对齐 + SystemField岗位"]
        M2["模块2: 表格化明细表 (Subform displayMode='table')<br/>+ Web Worker 行级联动 & 动态控件切换"]
        M3["模块3: 表单内嵌审批意见控件 (ApprovalOpinion)<br/>绑定节点 -> 自动回填意见/附件/签章/日期"]
    end

    subgraph BE["Core + BPM-Biz 引擎与签章能力"]
        M4["模块4: 个人电子签章中心 (sy_bpm_user_signature)<br/>节点签章策略 + 审批弹窗自动带出/手写"]
        M5["模块5: 流转意见增强 (部门/接收人/签章快照)<br/>FlowOpinionList(流转意见/与我相关) + 流程状态/相关资源"]
    end

    subgraph DEMO["配置化装配与演示 SQL 交付"]
        M6["模块6: 通用工作日历工时计算 Bean + 演示数据集<br/>全量幂等 SQL 脚本(组织/签章/表单/流程/数据源)"]
    end

    M4 --> M3
    M4 --> M5
    M5 --> M3
    M1 --> M6
    M2 --> M6
    M3 --> M6
```

---

### 模块 1：公文/纸质表格风格表单 & 系统字段增强（P0）

#### 1.1 全局主题配置（`globalConfig.pc`）
- 新增：
  ```json
  {
    "formTheme": "paper",
    "paperTitle": "请休假审批表",
    "paperTitleFontSize": 22,
    "paperBorderColor": "#333333"
  }
  ```
- **发起态 vs 审批/归档/打印态**：
  - 编辑/发起态：表格为 `1px solid var(--paper-border-color)` 实线边框，单元格内输入框紧凑展示，`isShowLabel` 在表格内默认为 `false`；
  - 只读/归档/打印态：自动挂载 `.er-paper-readonly` 样式类，隐藏 Element Plus 输入框/下拉框的 border、box-shadow、suffix 箭头，内容以纯净排版居中/左对齐呈现，**详情页与打印预览 100% 视觉一致**。

#### 1.2 `TableLayout.jsx` 与静态文本单元格增强
- 表格属性面板（`PropsPanel.vue`）新增：边框样式（实线 / 虚线 / 无边框）、边框颜色、单元格内边距；
- 单元格（`td`）选中态新增属性：水平对齐（左/中/右）、垂直对齐（上/中/下）、背景色、固定列宽百分比；
- 补充轻量「静态标签文本（`StaticText`）」或复用 `Html` 组件用于表格标签单元格（如「姓名」「部门」「岗位」「部门负责人」等），支持字体加粗、字号、居中对齐。

#### 1.3 `SystemField` 系统上下文扩展
- 后端新增轻接口 `GET /bpm/process/user-context`，返回当前登录人完整上下文：`{ userId, nickname, deptId, deptName, postNames, employeeNo, mobile }`。
- `SystemField`（PC + Mobile + PropsPanel）新增 `sysType`：`postName`（岗位）、`employeeNo`（工号）、`mobile`（手机号），并新增 `renderMode: 'text' | 'input'`。

---

### 模块 2：表格化明细表（Subform Grid）与行级动态联动引擎（P0）

#### 2.1 `SubformLayout.jsx` 表格模式（`displayMode: 'table'`）
- 在 `SubformLayout` 配置项新增：
  - `displayMode: 'table' | 'card'`（PC 端支持 `table` 横排网格表；移动端自动降级为 `card` 卡片流）
  - `showSelection: true`（显示复选框列，支持全选/多选）
  - `showIndex: true`（显示序号列 `1, 2, 3...`）
  - `allowCopyRow: true`（工具栏显示「复制勾选行」按钮）
  - `showPagination: false`（可选开启前端分页条：`共 N 条`、`10条/页`、`跳至 X 页`）
  - `summaryRow: { enabled: true, label: '合计', color: '#dc2626' }`（底部 `<tfoot>` 合计行，精准对齐在开启 `enableSummary` 的数值列正下方）
- 工具栏（编辑态位于明细表右上角）：`+` 新增行、`-` 删除勾选行、`复制` 深拷贝勾选行插入末尾、可选 CSV 导入导出。
- 列级属性：`colWidth`、`align`、`enableSummary`、`summaryType`（`sum` / `avg` / `count`）。

#### 2.2 行级动态联动引擎（`use-form-enhance.ts` 扩展）
1. **Web Worker JS 沙箱新增行级 API**：
   ```ts
   ctx.getRowValue(subformKey: string, rowIndex: number, colKey: string): any
   ctx.setRowValue(subformKey: string, rowIndex: number, colKey: string, value: any): void
   ctx.getSubformRows(subformKey: string): Array<Record<string, any>>
   ctx.setRowCellState(subformKey: string, rowIndex: number, colKey: string, patch: {
     disabled?: boolean
     required?: boolean
     visible?: boolean
     renderAs?: 'default' | 'time' | 'select' | 'text' | 'hidden'
     options?: Array<{ label: string; value: any }>
     placeholder?: string
   }): void
   ```
2. **单元格级动态形态渲染**：
   - 在 `state` 中维护 `subformCellStates: Map<string, CellState>`（key 为 `${subformKey}:${rowIndex}:${colKey}`），删行/插行时同步维护索引；
   - `Time/pc.vue` 等控件读取 `cellState.renderAs`，支持同一列在不同行动态渲染为 `el-time-picker (HH:mm)`、`el-select (上午/下午)` 或只读 `-`。
3. **可视化行级数据源联动**：
   - 支持 `triggerField: 'subformKey.colKey'`，触发时自动解析 `${row.colKey}`、`${user.id}` 参数并回填当前行目标列。

---

### 模块 3：表单内嵌「节点审批意见」控件（`ApprovalOpinion`）（P0）

#### 3.1 组件 Schema
```json
{
  "type": "approvalOpinion",
  "label": "节点审批意见",
  "icon": "signature",
  "options": {
    "isShowLabel": false,
    "bindMode": "nodeKey",
    "bindNodeKeys": ["k_dept_mgr"],
    "bindNodeNames": ["部门负责人"],
    "includeActions": ["APPROVE", "AGREE", "REJECT"],
    "displayStrategy": "latest",
    "showOpinion": true,
    "showAttachments": true,
    "showSignature": true,
    "signatureHeight": 42,
    "dateFormat": "YYYY-MM-DD",
    "align": "center",
    "emptyText": ""
  }
}
```

#### 3.2 设计态与运行态闭环
- **设计态**：在流程创建向导中配置表单时，右侧 `PropsPanel.vue` 的「绑定节点」下拉自动读取当前流程模型的节点列表（`nodeKey` + `nodeName`），同时支持自由输入节点名称。
- **发起态**：渲染为空白只读区（仅保持表格结构完整）。
- **审批/归档/打印态**：`approvalDetailItem.vue` 与 `printer.vue` 通过 `provide('bpmApprovalRecords', activeData)` 注入审批记录，`ApprovalOpinion/pc.vue` 自动按绑定规则过滤并渲染意见正文、审批附件（`相关附件: xxx`）、手写签名图（无图降级为姓名文本）及审批日期。
- **提交过滤**：`preview.vue#getData()` 自动跳过 `approvalOpinion`，不写入 `formData`。

---

### 模块 4：个人电子签章库 + 审批签章闭环（P0）

#### 4.1 数据库 DDL（`yubb-saas-pro`）
```sql
CREATE TABLE `sy_bpm_user_signature` (
  `id`            bigint NOT NULL COMMENT '主键ID',
  `tenant_id`     bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id`       bigint NOT NULL COMMENT '用户ID',
  `name`          varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '签章名称',
  `sign_type`     tinyint NOT NULL DEFAULT '1' COMMENT '类型: 1-手写签名 2-个人名章',
  `image_url`     varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '透明底PNG图片URL',
  `is_default`    bit(1) NOT NULL DEFAULT b'0' COMMENT '是否默认签章',
  `status`        tinyint NOT NULL DEFAULT '0' COMMENT '状态: 0-启用 1-停用',
  `creator`       varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `creator_name`  varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建人名称',
  `create_time`   datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`       varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `updater_name`  varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新人名称',
  `update_time`   datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`       bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_sig_tenant_user` (`tenant_id`, `user_id`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 个人电子签章表';
```

#### 4.2 接口、节点配置与弹窗闭环
- 个人签章接口（`BpmUserSignatureController`）：`my-list`、`my-default`、`save`、`delete`、`set-default`。
- 节点配置（`approver.vue` -> `NodeModel.extendConfig`）：`signatureMode: 'none' | 'optional' | 'required'`、`autoUseDefaultSignature: true`。
- 审批提交（`TaskConsentDTO` / `ProcessApprovalDTO` -> `BpmProcessTaskServiceImpl` -> `FlowTaskListener`）：校验强制签章策略，将 `signatureUrl` 持久化到 `FlowApprovalContent`。
- 前端弹窗（`consentOrRefuseDialog.vue`）：预览默认签章 / 切换签章 / 临时透明底手写重签 / 清除；工作台增加「我的电子签章」管理弹窗。

---

### 模块 5：泛微风格「流转意见」与详情页信息架构升级（P1）

#### 5.1 Core 与后端数据增强
1. **`ApprovalContent` & `FlowApprovalContent` & `FlowTypeConverter`（`shengyu-core`）**：
   - 新增 `signatureUrl`、`operatorDeptName`、`operatorAvatar`、`receivers`（`List<NodeAssignee>`），并修复 `FlowTypeConverter` 补全全部字段拷贝。
2. **`FlowTaskListener.java`（`yubb-saas-pro`）**：
   - 保存审批记录前自动通过 `AdminUserApi` + `DeptApi` 写入 `operatorDeptName` 与 `operatorAvatar`；
   - 抄送/传阅事件直接将抄送目标写入 `receivers` 并保留操作人部门/签章；
   - 审批通过/提交/驳回/转交事件在保存记录后暂存至同事务 `ThreadLocal`，引擎紧接着触发下一节点 `handleCreateEvent(...)` 时，将真实生成的 `taskActors` 回填至前驱审批记录的 `content.receivers` 并更新入库。

#### 5.2 前端详情页与 `FlowOpinionList.vue`
- 顶栏与 4 大主 Tab：`流程表单`（下方直接衔接流转意见）| `流程图` | `流程状态` | `相关资源`（聚合主表单与审批记录全部附件）；
- `FlowOpinionList.vue`：支持 `流转意见` / `与我相关` 子 Tab 切换、倒序/正序切换、姓名后两字彩色头像 + 部门 + 意见正文 + 手写签名图 + 审批附件 + `接收人：xxx` + `{时间} [{节点名} / {操作类型}]`；
- Flutter 端 `BpmHistoryRecord` 与 `bpm_timeline.dart` 同步渲染签名图、部门与接收人。

---

### 模块 6：通用工作日历工时计算 Bean + 演示站开箱 SQL 脚本套件

#### 6.1 通用 `@BpmAction` 引擎内置数据源 Bean
1. **`bpmWorkDurationCalculator`**：基于 `BpmWorkCalendarServiceImpl` 实现参数化工时/天数计算（入参：`startDate`, `startTime`, `endDate`, `endTime`, `unitMode`, `workStart`, `workEnd`, `lunchStart`, `lunchEnd`, `excludeHolidays`），通用支撑请假/加班/出差等所有考勤类表单。
2. **`bpmDemoLeaveBalanceProvider`**：演示站假期余额数据源示例 Bean（真实客户切换为对接自身 EHR/HR 系统的 `HTTP_API` 或 `SQL_QUERY` 即可，表单与流程零修改）。

#### 6.2 演示站开箱即用 SQL 脚本套件（100% 虚构脱敏数据）
落地目录：`sql/mysql/bpm_demo/`（幂等设计，可直接刷入演示站生产库）：
1. **`01_bpm_signature_ddl_and_menu.sql`**：`sy_bpm_user_signature` 建表 DDL + 电子签章菜单与权限。
2. **`02_bpm_demo_org_users_signatures.sql`**：虚构公司「星辰科技有限公司」部门（`产品研发部`/`人力资源部`/`公司管理层`/`集团管理层`）、岗位、6 名演示账号（`linfeng` 林峰、`chenming` 陈明、`zhouya` 周雅、`zhaokai` 赵凯、`liwei` 李伟、`wangtao` 王涛）及预置的透明底演示手写签章记录。
3. **`03_bpm_demo_leave_config.sql`**：请假类型字典、工作日历演示数据、2 条 `sy_bpm_datasource` 注册记录、「请休假审批表」完整公文表格表单模板 JSON、「请休假审批」完整流程模型 JSON（`发起人 -> 部门负责人 -> 人事 -> 分管领导(签章+自动抄送王涛) -> 公司领导(签章) -> 条件分支(时长>40h走集团领导) -> 申请人确认 -> 归档`）。

---

## 四、分阶段实施排期与验收门禁

| 阶段 | 范围与核心交付 | 验收标准 |
| :--- | :--- | :--- |
| **Phase 1（后端 Core + Biz 底座 & 签章）** | 1. `shengyu-core`：`ApprovalContent`/`FlowApprovalContent`/`FlowTypeConverter` 扩展 4 字段并本地 `mvn install`；<br/>2. `yubb-saas-pro`：`sy_bpm_user_signature` 全套 CRUD、`BpmProcessTaskServiceImpl` 签章校验、`FlowTaskListener` 部门快照与同事务 `receivers` 回填、`user-context` 接口、通用工作日历工时计算 `@BpmAction` Bean + 演示余额 Bean；<br/>3. 后端单测全绿。 | Core + Biz 编译与单测通过，审批提交可落库签章/部门/接收人，签章与工时数据源接口可用。 |
| **Phase 2（Vue3 表单设计器 + 详情页 + 流转意见）** | 1. `formTheme: 'paper'` 公文主题 + `TableLayout` 实线/对齐 + `SystemField` 岗位 + `Time` `HH:mm`；<br/>2. `SubformLayout` 表格化模式 + `use-form-enhance` 行级联动与动态控件切换；<br/>3. `ApprovalOpinion` 节点审批意见控件；<br/>4. 个人签章管理弹窗 + `consentOrRefuseDialog` 签章集成 + `approver.vue` 签章策略配置；<br/>5. `ItemDrawer` 宽表适配 + `FlowOpinionList`（流转意见/与我相关/正倒序）+ 详情页「流程状态/相关资源」Tab。 | 前端 `pnpm build` / `typecheck` 通过，发起 -> 审批签章 -> 抄送 -> 申请人确认 -> 归档 -> 打印全链路闭环。 |
| **Phase 3（Flutter 对齐 + 演示站 SQL 套件交付）** | 1. Flutter `bpm_models.dart` & `bpm_timeline.dart` 兼容展示签名图、部门与接收人；<br/>2. 输出并校验 `sql/mysql/bpm_demo/` 3 份幂等演示 SQL 脚本（含透明底演示签章资源）。 | 刷入 SQL 后无需手工配置，直接登录演示账号即可完整跑通「年休假(小时)」与「育儿假(半天)」全链路审批归档演示。 |
