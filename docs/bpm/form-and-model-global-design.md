# BPM「表单管理」与「流程模型」全链路调研及全局优化设计文档

> **文档定位**：针对工作流后台治理双核心模块——「表单管理（`bpm/flow/form`）」与「流程模型（`bpm/flow/group`）」，完成前后端全链路源码级调研；对标 **泛微（Weaver e-cology）/ 钉钉宜搭** 的低代码治理体系，梳理现存功能断点与体验缺陷，给出企业级升级设计方案。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 流程创建入口与三类流程动态向导：[process-creation-entry-global-design.md](./process-creation-entry-global-design.md)（本文不再重复展开创建向导细节）
> - 表单编辑器内部组件与上传环境变量修复：[form-designer-global-design.md](./form-designer-global-design.md)

---

## 第一部分：表单管理（`src/views/bpm/flow/form`）

### 1.1 现有全链路现状调研

- **前端**：[form/index.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/form/index.vue) + [designForm.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/form/designForm.vue)，采用「左侧表单分类树（`FormCategoryController`）+ 右侧表单模板分页列表（`FormTemplateController`）+ 弹窗表单设计器（`er-form-editor`）」架构。
- **后端**：`FormCategoryController.java` 与 `FormTemplateController.java`（`/bpm/form-template/page`、`/create`、`/update`、`/status/{id}`、`/delete`），模板持久化在 `bpm_form_template` 表（含 `code`、`type`、`status`、`content`）。

### 1.2 大厂（泛微 / 宜搭）如何设计表单管理？

1. **表单资产全生命周期治理**：提供「预览、复制克隆、引用关系溯源（查看当前表单被哪些流程绑定）、版本对比/回滚、导入导出 JSON」。
2. **模板市场 / 预置开箱模板**：内置常见行政/人事/财务模板（请假、报销、用印、采购），支持一键基于模板创建，降低冷启动成本。
3. **表单类型清晰隔离**：「自定义在线设计表单」与「外部系统开发表单（URL 挂载）」有明确徽标、说明与字段映射规范。

### 1.3 现有设计缺陷清单

| 缺陷项 | 源码依据 / 现象 | 影响 |
| :--- | :--- | :--- |
| **缺少「预览」与「复制」操作** | `form/index.vue` L80-101 操作列仅有「设计表单」「编辑」「删除」 | 想看表单长什么样必须点进全屏设计器；想基于已有表单微调一份新表单无法一键克隆。 |
| **「已绑定」状态黑盒** | `form/index.vue` L75 & L95：`status === 3` 时仅展示「已绑定」标签并隐藏删除按钮 | 管理员不知道该表单被哪个流程模型绑定，无法点击溯源或解除绑定。 |
| **无表单模板版本快照** | `FormTemplateController#update` 直接覆盖 `content` | 线上修改表单结构后，无历史版本可回退，也难以追踪变更人/变更时间。 |
| **文件上传环境变量 Bug** | `designForm.vue` L23 拼接 `${VITE_APP_BASE_API}/admin-api/...` | 与 `.env.front` 的 `VITE_BASE_URL` / `VITE_API_URL` 不一致，上传易失败。 |
| **操作列交互不够统一** | 使用裸 `<LeIcon>`，且部分按钮缺少 Tooltip 提示 | 与全站统一的文字+图标轻量操作语言不一致。 |

### 1.4 全局优化设计方案

1. **操作列与功能补全**：
   - 增加「预览」（弹窗只读渲染 `er-form-preview`）、「复制」（后端新增 `/bpm/form-template/clone?id=xxx` 生成副本）、「导出 JSON / 导入 JSON」；
   - 点击「已绑定」标签弹出「引用流程列表」气泡/抽屉，展示绑定的流程名称、版本号与状态，支持一键跳转至对应流程模型。
2. **预置模板库（快速创建）**：
   - 「新增表单模板」支持选择「空白创建」或「从行业预置模板创建（请假/报销/采购/通用申请）」。
3. **安全修改提示与版本留痕**：
   - 当 `status === 3`（已被流程引用）点击「设计表单」保存时，给出友好提示「该表单已被 X 个流程引用，保存将同步影响新发起流程，是否确认」，并记录历史版本快照表（或变更日志）。

---

## 第二部分：流程模型（`src/views/bpm/flow/group`）

### 2.1 现有全链路现状调研

- **前端**：[group/index.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/group/index.vue) -> [listGroup.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/group/components/listGroup.vue) -> [CategoryItem.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/group/components/CategoryItem.vue) + [historyProcessList.vue](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/flow/group/components/historyProcessList.vue)。
- **后端**：`ProcessController.java`（`/list-category`、`/create`、`/clone`、`/sort`、`/update-state-{id}`、`/page-history`、`/delete`）与 `ProcessCategoryController.java`。

### 2.2 大厂（泛微 / 飞书）如何设计流程模型管理？

1. **清晰的流程分类体系与创建入口**：明确区分「自主审批流（内置表单）」「业务对接流（外部业务表单/代码回调）」「公共子流程（供主流程复用）」，新建时引导选择类型。
2. **高信息密度且克制的列表卡片**：每条流程模型清晰展示「图标 + 名称 + 绑定表单 + 版本号 + 启用状态 + 最近更新时间/修改人 + 运行中实例数」，操作区收拢为「编辑设计 / 版本历史 / 更多（复制、导出、测试发起、停用、删除）」。
3. **版本治理与安全发布**：区分「草稿态」与「已发布态」，支持测试发起（沙箱/发起预览）、一键切换历史版本。

### 2.3 现有设计缺陷清单

| 缺陷项 | 源码依据 / 现象 | 影响 |
| :--- | :--- | :--- |
| **创建入口缺失且 `processType` 写死** | `group/index.vue` L25 只有「创建业务审批」；`create/index.vue` L217 硬编码 `setProcessType('main')` | 无法区分创建「自主审批」「业务审批」「子流程」，导致子流程节点无新子流程可选。 |
| **「分组排序」功能实际上失效** | `group/index.vue` L74-78：`// 无效代码` 注释掉了 `flowGroupSortApi(data)` | 点击「分组排序 -> 完成」后不会持久化，刷新页面排序丢失。 |
| **列表项信息缺失且暴露英文 Key** | `CategoryItem.vue` L48-71 仅展示名称、版本、英文 `processKey`、状态 | 管理员无法直观看到「该流程绑了哪个表单」「最近谁改过」「当前有多少审批中实例」。 |
| **三套创建页代码重复** | `create/index.vue`、`create/business.vue`、`create/child.vue` 高度冗余 | 维护成本高，修一处样式或校验容易漏掉另外两处。 |
| **缺乏危险操作二次确认与导出** | 停用/删除缺少对「当前仍有 X 条运行中实例」的提示；缺少模型 JSON 导入导出 | 跨环境迁移（开发 -> 测试 -> 生产）只能手工重画流程图。 |

### 2.4 全局优化设计方案

1. **「新建流程」入口与统一创建向导**：
   - 将 `group/index.vue` 单一「创建业务审批」按钮升级为「+ 创建流程」三卡片引导弹窗，并重构 `create/index.vue` 动态支持 `main / business / child`。
   - **完整交互、路由闭环与前后端校验规范详见**：[process-creation-entry-global-design.md](./process-creation-entry-global-design.md)。
2. **修复并增强分组/流程排序**：
   - 修复 `group/index.vue` 中 `changeComponent('sort')` 的排序保存调用，确保拖拽分组顺序后点击「完成」真实落库。
   - 默认支持折叠/展开单个分组，并增加「全部展开 / 全部收起」与按类型筛选（全部 / 主流程 / 业务流程 / 子流程）。
3. **模型卡片企业化信息重构（`CategoryItem.vue`）**：
   - 左侧：图标 + 流程名称 + 描述摘要；
   - 中部：绑定表单标签 + 版本胶囊（`V3`） + 类型标签 + 启用/停用状态点 + 最近更新人/时间；
   - 右侧：主操作「编辑设计」「版本历史」「更多（测试发起、复制、导出模型、停用、删除）」。
4. **模型导入导出与安全停用**：
   - 新增「导出模型 JSON」与「导入模型」功能，支持跨租户/跨环境一键迁移流程定义（含表单结构与节点配置）。
