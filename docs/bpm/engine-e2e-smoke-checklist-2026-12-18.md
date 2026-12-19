# 流程引擎端到端冒烟清单（TEST-03）

> 日期：2026-12-18　适用版本：yubb-saas-pro + shengyu-core 1.1.0
> 说明：本清单需要可运行的数据库/Redis/前端环境，由测试或运维人员按步骤执行并勾选。自动化门禁见 `scripts/ci-bpm-gate.sh`。

## 0. 前置准备

- [ ] 执行 `sql/mysql/shengyu-saas.sql`（新库）或按序执行 `upgrade-w9-observability.sql` 等升级脚本
- [ ] 后端 `shengyu-server` 启动成功，`shengyu.bpm.enabled=true`
- [ ] 前端 `shengyu-ui-admin-vue3` 登录 admin 账号，具备 `bpm:*` 权限
- [ ] 准备至少 2 个用户（发起人、审批人）与 1 个部门、1 个岗位

## 1. 流程模型与校验

- [ ] 新建流程模型，拖入 发起人 → 条件分支 → 审批节点（指定成员）→ 结束节点，保存成功
- [ ] 审批节点不配置处理人保存，提示“指定成员审批配置错误/未设置处理人员”
- [ ] 条件分支配置两个无条件默认分支保存，提示“存在多个条件表达式为空”
- [ ] 删除所有审批节点仅保留抄送节点保存，提示“必须存在审批节点”
- [ ] 设计器校验与后端保存校验提示一致（同源 `ProcessModelValidator`）
- [ ] 流程模拟：输入金额 `8000` 命中大额分支；输入 `100` 命中默认分支（`ProcessSimulator`）

## 2. 发起与审批主流程

- [ ] 发起流程并填写表单，流程实例状态“审批中”，发起人收到已提交记录
- [ ] 审批人待办列表出现任务，审批通过后流程流转到下一节点
- [ ] 多人会签节点：全部通过才流转；一人驳回按配置驳回
- [ ] 或签节点：一人处理即流转，其余待办自动取消
- [ ] 驳回：驳回到指定节点/发起人，流程记录与待办正确
- [ ] 撤回：发起人在允许撤回配置下撤回成功；不允许时提示“该审批流程不允许撤回”
- [ ] 加签（前加签/后加签）与减签：待办与审批记录正确
- [ ] 转办：原审批人待办转给目标人，记录转办痕迹
- [ ] 代理：配置代理关系后代理人可办理，记录代理标识
- [ ] 抄送：流程中/结束后按 `allowCcAfterEnd` 抄送成功
- [ ] 条件分支与路由跳转：按表单变量走正确分支
- [ ] 子流程节点：主流程发起子流程，子流程结束回调主流程继续
- [ ] 并发提交防护：同一任务双击/并发提交仅一次成功，另一次提示“此流程已被处理，请勿重复提交”

## 3. 前后置处理器与生命周期钩子

- [ ] 节点配置前置处理器（如 `validate_rule`），不满足时阻断提交并给出提示
- [ ] 节点配置后置处理器（`onAction=approve`），审批通过后动作执行且触发器日志有记录
- [ ] 流程设置配置 `beforeSubmit` 钩子，发起前写入流程变量并可在后续节点读取
- [ ] 配置 `onStart` / `onApproveEnd` / `onTerminate` 钩子，执行时机与日志正确
- [ ] 后置处理器失败重试：模拟下游失败，记录 `exec_status=2`，按退避重试后成功或进入死信 `exec_status=3`

## 4. 审批矩阵

- [ ] 矩阵规则中心新增矩阵（如费用报销），配置条件行与结果列
- [ ] 发起流程命中矩阵，审批人按矩阵结果解析
- [ ] 未命中矩阵时走兜底审批人，审计/日志可查
- [ ] 矩阵含下级部门/角色/部门负责人等动态解析正常
- [ ] 矩阵停用后不再生效，走兜底

## 5. 超时 / SLA / 提醒

- [ ] 节点配置超时自动通过（`termAuto=true, termMode=0`），超时后任务自动通过
- [ ] 节点配置超时自动拒绝（`termMode=1`），超时后任务自动拒绝
- [ ] 节点配置超时升级/转办，超时后升级给上级或转办
- [ ] 配置提醒时间，到达后生成提醒并记录提醒次数
- [ ] 定时器节点/触发器节点到达时间自动执行

## 6. 触发器与数据源

- [ ] 数据源管理新建 DICT 类型数据源（`dictType=sys_sex`），测试执行返回字典项
- [ ] 新建 SQL_QUERY / HTTP_API / SPRING_BEAN 数据源测试执行正常，危险 SQL 被拦截
- [ ] 触发器节点配置动作（系统日志/HTTP Webhook/Spring Bean/数据源），执行后日志有记录
- [ ] 触发器 Outbox：执行中→成功/失败重试/死信状态流转正确
- [ ] 触发器异常重试与补偿恢复任务可扫描到待处理记录

## 7. 表单与表单模板

- [ ] 表单设计器新增/编辑字段、保存、预览正常
- [ ] 表单模板引用次数统计正确；被引用模板删除/停用受保护
- [ ] 流程绑定表单后，发起页正确渲染字段与联动

## 8. 监控 / 审计 / 链路追踪

- [ ] 流程监控页 5 张指标卡数据与数据库统计一致（运行中、超时/逾期、触发器异常/成功率、已办结/平均耗时、自动通过率）
- [ ] 指标口径 tooltip 展示正常
- [ ] 近 7 日趋势柱状图与每日数据一致；积压告警 banner 在阈值触发时展示
- [ ] 节点耗时 / 瓶颈分析 Top3 与详情弹窗（7/30/90 天切换）数据正确
- [ ] 审计日志包含操作人、动作、`hook_type`（操作/钩子/超时/告警）与 `trace_id`
- [ ] 点击“查看同链路”可按 `trace_id` 串联查询审计日志与触发器日志
- [ ] 监控告警：开启 `shengyu.bpm.monitor.alert.enabled=true` 并配置接收人，达到阈值后收到站内信且审计有 `MONITOR_ALERT` 记录；告警间隔内不重复发送

## 9. 权限与安全

- [ ] 无 `bpm:monitor:query` 权限账号访问监控接口返回 403
- [ ] 触发器动作仅允许已登记/授权动作，非法动作被拒绝
- [ ] 数据源 SQL 写操作/多语句被拦截

## 10. 核心抽取回归（core 1.1.0）

- [ ] 业务启动日志无 Bean 冲突（`BpmScheduler` 默认未启用）
- [ ] 业务审批流程中前置/后置处理器仅执行一次（`spi.biz-driven=true`）
- [ ] `BpmDictProviderImpl` 字典数据源返回 `label/value/colorType/sort`
- [ ] 流程保存时模型校验器生效（可达性/条件分支/审批人）

## 11. 自动化门禁（可重复执行）

```bash
# 一键门禁：后端单测 + 前端纯逻辑测试 + 静态检查 + SFC 校验 + 生产构建
bash scripts/ci-bpm-gate.sh
# 仅静态与单测（跳过构建）
SKIP_BUILD=1 bash scripts/ci-bpm-gate.sh
```

- [ ] 后端测试通过（当前 49 tests）
- [ ] 前端纯逻辑测试通过（当前 28 passed）
- [ ] `scripts/bpm-static-check.sh` 全部 OK
- [ ] `scripts/sfc-check.mjs` 全部 BAD 0
- [ ] `vite build` 成功

---

## 附：2026-12-18 本地环境自动化冒烟执行记录

> 环境：本地 MySQL（`shengyu-saas` 库）+ Redis + `shengyu-server`（profile=local）+ 冒烟账号 `smoke_admin@test.com`（角色授权链路账号）。
> 执行方式：HTTP API 自动化脚本 + SQL 校验（多子表单/callAi/提前放行主链路 10/10 通过）。

### 已执行并通过

| 用例 | 结果 |
| :--- | :--- |
| 菜单授权链路（`upgrade-menu-auth.sql`：tenant_menu 补录 + 套餐 menu_ids + platform/system_role_menu 授权 + 老库套餐兜底补发） | ✅ 登录用户菜单树含 AI 模型配置 / 套打模板 / OpenAPI 应用 |
| 工作日历手动批量维护（`save-batch` 法定节假日/调休补班 + `list`） | ✅ |
| 套打模板（`save` + `page` + 内容占位符存储） | ✅ |
| OpenAPI 应用创建（Key/Secret 一次性签发） | ✅ |
| OpenAPI 签名调用（正确签名进入业务层；错误签名/过期时间戳拒绝） | ✅ |
| 流程模型创建（subFormConfigs×2 + callAi/aiConfig + 定时节点 + 条件分支）与发布 | ✅ |
| 流程发起（表单 + 业务主键） | ✅ |
| **延迟节点提前放行**（发起人权限，timer 任务到期前放行并流转） | ✅ |
| **必填子表单缺失拒绝**（requiredOnAgree 后端强制） | ✅ |
| **多子表单提交**（{subForms:[...]} 新格式双表单） | ✅ |
| **子表单快照持久化**（sy_bpm_process_approval.content.subFormSnapshot 含双模板快照） | ✅ |
| **回写驱动条件分支**（子表单 amount=666 覆盖主表单 100，命中「大额复核」分支） | ✅ |
| callAi 自动预审降级（无可用模型时任务保留转人工，不阻断链路） | ✅ |

### 冒烟发现并已修复的缺陷（全链路检查产出）

| # | 问题 | 修复 |
| :--- | :--- | :--- |
| 1 | OpenAPI 端点未进安全/租户放行名单（签名调用被登录拦截） | `application.yaml`：`shengyu.security.permit-all-urls` + `shengyu.tenant.ignore-urls` 增加 `/open-api/bpm/**` |
| 2 | `sy_bpm_print_template`/`sy_bpm_open_app` 建表缺 `creator_name`/`updater_name`（BpmBaseDO 映射，分页即 500） | 升级 SQL 补列 + 本地库 ALTER |
| 3 | OpenAPI 鉴权查应用被租户行级拦截（TenantContextHolder 无租户） | `getByAppKey` 走 `TenantUtils.executeIgnore` 跨租户查询 |
| 4 | `FlowTaskListener` 复制审批内容时丢弃 `subFormSnapshot`（多挂载快照不落库） | 补拷贝 `subFormSnapshot` |
| 5 | `earlyReleaseTimerTask` 发起人判断 `Long.equals(String)` 恒 false | 改为字符串形式比较 |
| 6 | 老库 schema 漂移（缺 `sy_bpm_trigger_log.idempotent_key/trace_id`、`sy_bpm_matrix_version/hit_log` 表） | 按仓库 schema 自动 diff 补齐 |
