# 流程引擎人工测试前修复报告（2026-12-18 夜）

> 本文档记录人工测试前的菜单乱码修复、业务数据清理、全流程覆盖自测与 UI 飘移修复。

## 1. 菜单乱码（已修复）

**现象**：左侧菜单、标签页乱码（`å·¥ä½œæµä¸å¿ƒ` 等），页面静态文案正常。

**根因**：W9~W12 升级 SQL 以错误编码会话执行入库，`platform_menu` / `tenant_menu` 新增菜单 name 双重 mojibake（UTF-8 字节被 Latin-1 二次解读再存入）。SQL 文件本身多数是好的（`shengyu-saas.sql` 内 506900000000002-007 例外，文件内也是坏的）。

**修复**：
- `sql/mysql/upgrade-fix-menu-encoding.sql`：两表 28 行 UPDATE 回正确中文（AI 模型配置、工作流中心、表单管理、流程模型、流程设计、流程监控、转办配置、流程办理、套打模板、OpenAPI 应用、应用版本*）。
- `shengyu-saas.sql` 文件内 6 处坏 name 同步修复。
- REGEXP 全表扫描残留坏编码 0 行；菜单 API 已返回正常中文。

**遗留**：`shengyu-saas.sql` 另有 74 处 IM 模块历史 mojibake（多为 DDL COMMENT），不影响功能，低优先级。

## 2. 业务数据清理（已完成）

- TRUNCATE 全部流程引擎业务表（24 张）：实例/任务/历史/审批/触发器日志/流程定义/表单模板/套打/OpenAPI 应用/矩阵/收藏/最近发起/AI 审单痕迹等。
- 保留：`sy_bpm_work_calendar`（3 行基础节假日）、`sy_bpm_datasource`、分类表结构。
- 补建 `sy_bpm_form_category` / `sy_bpm_process_category` id=1（创建模型/表单的分类必填校验依赖）。

## 3. 全流程覆盖自测（34 PASS / 0 FAIL）

自测脚本 `/tmp/bpm_fullcover_test.py`，创建并走通「全流程覆盖审批」模型：

| 能力 | 验证点 | 结果 |
|---|---|---|
| 触发器节点 (type 7) | system_log 动作、async 执行、trigger_log 记录 | PASS |
| callAi + 多子表单 | 双子表单挂载、字段权限、必填拒绝、快照隔离 | PASS |
| 变量回写 | 子表单 amount=666 覆盖主表单 → 命中「大额分支」 | PASS |
| 条件分支 | amount>=500 大额 / else 小额 | PASS |
| 会签 | examineMode=2 | PASS |
| 抄送 | type 2 历史落库 | PASS |
| 并行分支 | 审批 + 延迟 2h 双线并行 | PASS |
| 延迟节点提前放行 | timer/early-release | PASS |
| 子流程 | callProcess（id:name）子实例任务、办结回推 | PASS |
| 或签 | examineMode=3 | PASS |
| 包容分支 | 条件真走 E / 条件假不生成 F | PASS |
| lifecycleHooks | beforeSubmit 拦截、onStart/onApproveEnd set_field、onTerminate | PASS |
| 发起标题/紧急度 | ext_info 落库 | PASS |
| OpenAPI | HMAC-SHA256 签名通过 / 错误签名拒绝 | PASS |

## 4. 修复的真实缺陷（3 项）

1. **`ProcessTaskDTO` 缺 `triggerError` 字段**（高优）
   - `BpmQueryMapper.xml` 的「只看触发器异常」过滤条件引用 `dto.triggerError`，DTO 无该属性 → OGNL `NoSuchPropertyException` → **所有任务/实例列表查询 500**。
   - 修复：`ProcessTaskDTO` 补 `Boolean triggerError` 字段。

2. **`FlowTaskTrigger` async 触发器悬挂**（高优）
   - `CompletableFuture.runAsync` 无 `exceptionally` 回调，异步异常被静默吞掉；
   - `asyncExec` 在 `flwTask == null` 时静默 return，Outbox PENDING 日志永久悬挂、流程节点不推进、后续重试被幂等拦截。
   - 修复：异常兜底（记日志 + markLogFailure + finish 推进节点）+ null 路径同样兜底。默认 async 模式全流程复测通过。

3. **`ProcessModel.buildParentNode` NPE**（改进项，未改）
   - modelContent 缺 `nodeConfig` 包装时 NPE → 500「系统异常」，无友好提示。建议后续加结构校验报「模型结构不合法」。

## 5. UI 飘移（已修复）

**现象**：页面操作时元素漂移、发飘。

**根因**：`shengyu-ui-admin-vue3/src/styles/astra-console.scss`（平台端 `@use` 共用同一文件）的位移动效：

| 位置 | 原样式 | 修复 |
|---|---|---|
| 主按钮 hover | `transform: translateY(-1px)` 上浮 | 仅保留阴影加深 |
| 卡片 hover | `transform: translateY(-2px)` 上浮 | 仅保留阴影加深 |
| 入场动画 | `translateY(6px) scale(.995)` 升浮入场 | 纯 `opacity` fade |
| 按钮 active | `scale(.98)` 按压缩放 | `transform: none` |
| 表格行 | `transition` 含 `transform` | 仅 `background-color` |

**验证**：vite `build --mode prod` 通过；dev server HMR 已生效，刷新页面即可体验。

## 6. 环境与账号

| 服务 | 地址 | 账号 |
|---|---|---|
| 后端 | http://localhost:48080 | - |
| 租户端 | http://localhost:8001 | smoke_admin@test.com / Smoke@123456 |
| 平台端 | http://localhost:8002 | admin / Smoke@123456（已重置） |

保留在库中的人工测试资产：流程模型「全流程覆盖审批-*」「全覆盖-子流程-*」、子表单「覆盖-费用/明细子表单」、套打「覆盖套打-*」、OpenAPI 应用「覆盖OpenAPI-*」（app_secret 明文在 `sy_bpm_open_app`）。

## 7. 门禁

- bpm-biz 单测：71 tests / 0 failures
- 前端：vite build prod 通过
- 全覆盖自测：34 PASS / 0 FAIL
