# BPM 发起页 / 详情页 / 工作日历 / 节点子表单 设计与落地核查报告（2026-12-18）

> 核查范围：`launch-center-global-design.md`、`process-detail-global-design.md`、`subform-global-design.md`、`enterprise-bpm-advanced-capabilities.md`、`engine-enterprise-refactor-master-plan-2026-12-18.md` 对照现有前后端源码逐项核验。
> 本次同步完成：core 工作日历默认实现增强、业务租户工作日历扩展、节点子表单 4 处缺口修复、详情页单一实现收敛、发起页收藏/最近发起。

---

## 一、发起流程页与流程详情页：统一设计目标完成度

### 1.1 发起流程页（对标泛微流程新建门户 / 飞书审批）

| 设计目标 | 当前实现 | 状态 |
| --- | --- | --- |
| 个人审批工作台一体化（待我审批/我发起的/抄送我的/我已审批/草稿箱） | `views/bpm/approve/center/index.vue` 顶部 6 个 Tab（含发起流程、草稿箱）带实时徽标；旧 `/bpm/launch` 已重定向至 `/bpm/center?tab=launch` | ✅ |
| 去技术化流程卡片（隐藏 processKey、展示 remark/图标） | 卡片展示中文名 + `remark`（兜底“点击填写并提交审批”）+ 流程图标，不展示 `processKey` | ✅ |
| 搜索 + 分类筛选 | 发起 Tab 提供流程名称/说明/分组实时搜索 + 分类 Pill（全部/各分类计数） | ✅ |
| 常用与最近发起（收藏星标） | 本次新增：卡片星标收藏、最近发起记录（localStorage，最多 8 个置顶“常用与最近发起”区） | ✅（本地存储，跨设备同步待后端偏好表） |
| 草稿箱闭环 | 草稿 Tab 列表 + “继续编辑”回填 `ItemDrawer` | ✅ |
| 全局无感发起入口 | `layout/components/ToolHeader.vue` 顶部快速发起图标 + `QuickLaunchModal`；办理中心顶部“发起流程”按钮 | ✅ |
| 填报抽屉体验（双栏、上传修复） | `ItemDrawer.vue` 80% 宽屏左右分栏（7/5），`getUploadUrl()` 统一上传地址 | ✅ |
| 抽屉自定义标题与紧急程度 | 后端发起接口无紧急度/标题字段，前端未提供 | ❌ 待后续（需扩展 `TaskStartDTO` 与列表透出） |

**结论**：发起页 P0/P1 目标已完成，P2 仅剩“自定义标题/紧急程度”未落地；收藏/最近发起已从“仅设计”补齐为可用能力。

### 1.2 流程详情页（对标单一自适应容器、多视角同构渲染）

**本次收敛结果**：
- 删除重复实现 `approvedContent.vue`（1024 行）、`approvalIndex.vue`、`approvedItem.vue` 及 6 个旧列表包装页（`pendingApproval/approved/myApplication/myReceived/pendingClaim/allFlow`）。
- 路由 `/bpm/pending-approval`、`/bpm/approved`、`/bpm/my-application`、`/bpm/my-received` 统一重定向到 `/bpm/center?tab=...`。
- 详情页现仅保留 `approvalDetailItem.vue` 一套实现，同时服务「流程办理中心」与「流程监控」穿透。

| 设计能力 | 实现情况 | 状态 |
| --- | --- | --- |
| 单一详情组件 + 多视角（待办/我发起/已办/抄送/监控） | 统一 `approvalDetailItem.vue`，由 `currentTaskType` / `currentHandler` / 权限标志位驱动 | ✅ |
| 主表单字段级权限（只读/可编辑/隐藏） | 按字段 `id` 过滤隐藏字段并重写 `opera`，不再按索引 splice | ✅ |
| 审批信息 / 流程图 / 审批记录 / 触发器日志 四 Tab | `tabList` 动态生成（有触发器日志时展示第四 Tab） | ✅ |
| 父子流程关联穿透条 | 顶部展示“来自主流程 / 关联子流程”可点击穿透 | ✅ |
| 当前节点附加子表单 | 渲染 `er-form-preview`、校验并随 `nodeSubFormData` 提交；本次修复“仅 allowRefuse/allowRejection 时才加载”的缺陷，改由 `currentHandler` 判定 | ✅ |
| 历史节点子表单快照回溯 | `ApprovedRecordDrawer` 已支持；本次在公共 `VerticalStep` 时间轴新增“节点补充表单：查看填报内容”弹窗（只读 `er-form-preview` 渲染快照） | ✅ |
| 打印 / 催办 | 头部打印入口（`printer.vue`）+ 催办 60 分钟冷却 | ✅ |
| 运维态穿透（变量查看/跳转/重选审批人） | 流程监控抽屉 + 运维干预弹窗 | ✅ |
| 延迟节点倒计时与提前放行 | 未实现（详情接口未下发 timer 节点到期时间） | ❌ 待后续 |
| 触发器失败横幅提示 | 已有触发器日志 Tab，未做顶部异常横幅 | ⚠️ 部分 |
| AI 审单助手 / 套打 PDF 模板 / 评论互动 | 属 `enterprise-bpm-advanced-capabilities.md` 第三阶段，未落地 | ❌ 规划中 |

**结论**：详情页“单一实现 + 多视角同构 + 字段权限 + 子表单 + 子流程穿透 + 审计日志”主体已完成；倒计时横幅、AI、套打 PDF 属高阶增强。

---

## 二、审批节点“工作日”指标：core 默认实现 + 业务扩展实现

### 2.1 核查发现（改造前）

- core 已有 `WorkCalendarService.isWorkday(LocalDate)`，默认实现 `DefaultWorkCalendarService` 仅判断周一至周五；
- `TaskServiceImpl.createTaskBase` 在 `termAuto=true && allowWorkMode=true` 时调用私有方法计算 `expireTime`；
- **业务系统没有任何 `WorkCalendarService` 实现**，导致节点“工作日”配置无法识别法定节假日/调休补班；
- 原计算从“下一个自然日”起算，当天上午创建 1 个工作日也会拖到次日 23:59，与运维直觉不符。

### 2.2 本次落地

**core（默认实现，开箱即用）**：
- `WorkCalendarService` 新增默认方法：
  - `isHoliday(LocalDate)`；
  - `calcExpireTime(LocalDateTime startTime, int workDays, LocalTime workTime)`：当天为工作日且未过截止时间则当天计为第 1 个工作日，跳过非工作日顺延；`workDays<=0` 按 1 天、`workTime` 默认 23:59；最多向后查找 10 年防死循环。
- `DefaultWorkCalendarService` 支持 `holidays`（法定节假日）与 `extraWorkdays`（调休补班，优先级最高）配置；
- `ShengyuBpmProperties` 新增 `shengyu.bpm.work-calendar.holidays / extra-workdays`，自动配置注入默认 Bean（`@ConditionalOnMissingBean`，业务 Bean 优先）；
- `TaskServiceImpl` 统一改用 `workCalendarService.calcExpireTime(...)`，移除私有计算逻辑；
- core 新增单元测试覆盖节假日、调休、当天计入、顺延等场景（core 共 11 tests 全绿）。

**业务（租户级扩展）**：
- 新增表 `sy_bpm_work_calendar`（`tenant_id / calendar_date / day_type(0工作日 1法定节假日 2调休补班) / name / remark`），同步写入 `sql/mysql/shengyu-saas.sql`、`sql/mysql/shengyu-bpm.sql` 与升级脚本 `sql/mysql/upgrade-work-calendar.sql`；
- 新增 `BpmWorkCalendarServiceImpl implements WorkCalendarService`：读取当前租户日历，60 秒本地缓存，未配置日期回退周末规则，查询异常自动降级 core 默认实现；
- 新增 `/bpm/work-calendar/list|save|delete` 管理接口（复用 `bpm:model:query/update` 权限）；
- 前端「流程模型管理」工具栏新增“工作日历”按钮与 `WorkCalendarDialog.vue`，支持按年份维护法定节假日/调休补班；
- 新增业务单测 `BpmW10WorkCalendarTest`（4 例）：租户日历生效、异常降级、按日期覆盖保存、年度查询。

### 2.3 后续可增强

- 工作日时段（如 `09:00-12:00,13:30-18:00`）与按小时 SLA 累加（当前为“工作日 + 截止时间”粒度）；
- 节点“提醒时间”同样按工作日计算（当前 `remindTime` 仍为自然时间）。

---

## 三、审批节点挂载子表单（对标泛微节点自定义表单）

### 3.1 核查结论：主体链路已通，存在 4 处缺口（本次已修复）

| 环节 | 实现位置 | 核查结果 |
| --- | --- | --- |
| 设计态选择子表单 | `scWorkflow/nodes/approver.vue`（`actionUrl` = `templateId:name`，`extendConfig.subFormConfig`） | ✅ 支持单选 1 个、预览、字段回写映射；本次新增“同意时必填”开关 |
| 模型持久化/任务创建 | core `NodeModel.actionUrl` → `BpmTask.actionUrl` → `BpmHisTask.actionUrl` | ✅ |
| 运行态加载/渲染/校验/提交 | `approvalDetailItem.vue` 拉取模板结构渲染 `er-form-preview`，同意前 `validate()`，提交 `nodeSubFormData` | ✅ 本次修复加载条件（原被 `allowRefuse || allowRejection` 错误限制） |
| 后端落库与回溯 | `BpmProcessTaskServiceImpl.consent` 写入 `ApprovalContent.subFormSnapshot`，审批记录/时间轴只读还原 | ✅ 本次 `VerticalStep` 补齐快照查看弹窗 |
| 字段回写驱动分支 | `extractSubFormWriteBackArgs` 按 `writeBackMappings` 合并进流程变量 | ✅ |
| 批量审批自动跳过 | `BpmProcessTaskServiceImpl` 批量同意跳过含子表单节点 | ⚠️ 原判断读取 `extendConfig.subFormTemplateId` 与实际 `subFormConfig.templateId` 不一致 → **本次修复** |
| 必填强校验 | 后端 `validateNodeSubFormRequired`（`requiredOnAgree=true` 且未传子表单则拒绝） | ✅ 本次补齐 |

### 3.2 与泛微的差距（后续可选）

- 单节点最多挂 1 个附加子表单（泛微支持多子表单/明细表混合）；
- 无子表单“字段级节点权限”（当前整张子表单可编辑）；
- 快照存于审批记录 `content` JSON 内（含 `formStructure` 结构快照，满足审计回溯），未拆独立 `sy_bpm_task_sub_form` 表；
- 子表单数据不参与打印模板/套打。

---

## 四、总落地状态与进一步优化点

### 4.1 总清单完成度（`engine-enterprise-refactor-master-plan-2026-12-18.md`，68 项）

- **已完成 60 项**：W4（SEC-01~06、REL-03/04/05、FORM-01、FE-10）、W5（REL-01/02/04/06/07/08/09、FORM-02）、W6（RULE-01~07）、W7（FE-01~09）、W8（FE-11~16、FORM-03/06/07/08）、W9（OBS-01~05、TEST-03/04/05）、W10（CORE-01~08）。
- **持续项 2 项**：TEST-01 后端单测、TEST-02 前端纯逻辑测试（每轮持续新增，当前 core 11 + 业务 53 + 前端 28）。
- **遗留 6 项**：
  - SEC-07 core `SpelBpmExpression` 危险类型加固；
  - SEC-08 附件上传校验与下载鉴权；
  - FORM-04/05/09/10（字段 key 校验与语义化、字段候选去噪分组、移动端预览、模板分页）。
- **高阶设计未落地（`enterprise-bpm-advanced-capabilities.md` 第三阶段）**：AI 审单助手与 `callAi` 自动预审、套打 PDF 模板与防伪码、IM 卡片微审批、OpenAPI 网关、流程打印模板管理。

### 4.2 进一步优化点（按优先级建议）

**P0（安全/稳定性）**
1. SEC-07：`SpelBpmExpression` 限制 `T()`/`Runtime`/`ProcessBuilder` 等危险类型；
2. SEC-08：附件上传类型/大小白名单与下载鉴权；
3. 工作日提醒与超时统一走 `WorkCalendarService`，补齐工作时段配置。

**P1（业务闭环与运维效率）**
4. 节点子表单：支持多子表单、子表单字段级节点权限、独立快照表（可选）；
5. 详情页：延迟节点倒计时/提前放行、触发器失败顶部横幅；
6. 发起抽屉：自定义流程标题与紧急程度（需扩展后端发起 DTO 与列表标识）；
7. 工作日历配置增加“导入年度节假日模板 / 按年份批量设置”；
8. 收藏与最近发起改为后端用户偏好接口，支持跨设备。

**P2（体验与高阶能力）**
9. FORM-04/05/09/10 表单设计器遗留优化；
10. 打印模板/套打 PDF、AI 审单助手、IM 卡片、OpenAPI；
11. 业务侧历史 `flowLong*` 字段命名清理（需同步测试反射字段名）。

---

## 五、本次验证结果

| 项目 | 结果 |
| --- | --- |
| core 单测 | 11 tests，0 failures / 0 errors |
| 业务后端单测 | 53 tests，0 failures / 0 errors（新增 `BpmW10WorkCalendarTest` 4 例） |
| 前端纯逻辑测试 | 28 passed |
| SFC 校验 | 188 文件，BAD 0（旧重复组件已删除） |
| 静态检查 | 4 项全部 OK |
| 前端生产构建 | `vite build --mode prod --outDir dist-gate` 通过 |

---

## 六、W11 后续落地更新（2026-12-18 追加）

> 本节更新第四节「总落地状态与进一步优化点」的后续进展，第四节记录的是核查当时的状态快照。

- **总清单 68 项已全部完成**（含「持续项」TEST-01/TEST-02 每轮持续新增用例）：SEC-07 core SpEL 加固、SEC-08 附件上传校验与下载路径合法性、FORM-04/05/09/10 核对确认已实现并收口。
- **P0 补充**：工作日提醒与超时统一走 `WorkCalendarService`（core `calcWorkdayRemindTime`），工作日历 core 默认实现、业务侧仅提供手动批量维护入口（**无导入**）。
- **P1 落地**：发起抽屉自定义标题/紧急程度、详情页触发器失败顶部横幅与定时/延迟节点倒计时、收藏与最近发起后端化（跨设备）。
- **AI 审单**：core 新增 `com.shengyu.framework.bpm.core.ai` SPI 与默认审单服务（不绑定厂商 SDK、失败降级不阻断审批）；业务侧在「系统管理 - AI 模型配置」提供独立外接大模型配置入口（OpenAI 兼容、Key 脱敏、连接测试），详情页「AI 审单」抽屉仅作辅助展示。
- **P2 落地**：业务侧 89 处 `flowLong*` 命名统一为 `bpmEngine`/`bpmContext`。
- **IM 卡片**：按用户要求搁置，待后续移动端同步推进。
- 详细落地明细、SQL 变更清单与验证结果见 `engine-w11-enhancement-report-2026-12-18.md`；core 契约补充见 `core-1.1.0-bpm-contract.md`。
- 验证（W11 收尾）：core 单测通过；业务 `bpm-biz` 65 tests、`infra-biz` 5 tests，均 0 failures/0 errors；前端 30 passed；SFC 188 BAD 0；静态检查 4 项 OK；`vite build --mode prod` 通过（另将设计器宽度表达式的 `eval` 替换为安全算术解析器）。
