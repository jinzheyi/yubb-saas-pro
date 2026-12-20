# core 引擎扩展能力与第三方接入指南（2026-12-19）

> 本轮 W14/W15 收口后，shengyu-core（shengyu-spring-boot-starter-bpm，当前 1.1.0，本地 install）新增/下沉的底座能力说明。
> 业务系统（yubb-saas-pro 及第三方）只需依赖 starter 并按本文实现/配置即可，引擎内核不感知任何具体业务渠道。

## 1. 待办通知 SPI（新增）

**core 侧**：`com.shengyu.framework.bpm.core.notify`

| 类 | 说明 |
|---|---|
| `BpmNotifyMessage` | 通知消息体：taskId/taskKey/taskName/instanceId/tenantId/eventType/assigneeIds/assigneeNames/startUserId/startUserName |
| `BpmNotifySender` | 渠道 SPI 接口，实现并注册为 Spring Bean 即可 |
| `BpmNotifyDispatcher` | 分发器，自动收集所有 Sender Bean；任一渠道异常只记日志，不阻断流程 |

**触发时机**：待办任务产生（`create` / `recreate` / `reApproveCreate`）时由 `TaskServiceImpl.taskNotify` 统一分发。

**业务实现示例（站内信，已在 yubb-saas-pro 落地）**：
`com.shengyu.module.bpm.framework.bpm.StationMessageNotifySender implements BpmNotifySender`，
模板编码 `bpm-task-created`（SQL 已内置），参数 `processName / nodeName / startUserName`。
邮件、短信、IM 渠道按同样方式实现即可，渠道由业务系统决定。

## 2. 表单人员字段作为审批人（新增 NodeSetType.formField = 10）

- 设计器：审批节点「审批人员类型」新增**表单人员字段**，从主表单的「人员选择」控件中选择（可多选，运行时取并集）。
- 后端：`FlowTaskActorProvider.resolveFormFieldTaskActors` 从流程参数读取字段值（单 ID 或 ID 列表均可），解析为待办人。
- 建议：发起表单中该字段设为必填，否则节点会因无人员而依赖「允许无人员时自动通过」。

## 3. 动态数据源执行引擎（自业务下沉 core）

**core 侧**：`com.shengyu.framework.bpm.core.datasource`

| 类 | 说明 |
|---|---|
| `BpmDataSourceExecutor` | 四类数据源执行器：DICT / SQL_QUERY / HTTP_API / SPRING_BEAN，统一入口 `execute(dsType, configJson, params)` |
| `BpmHttpSecurityGuard` | HTTP 外呼 SSRF 防护（协议白名单、域名白名单 `*.example.com` 通配、回环/内网/链路本地/云元数据地址拦截） |
| `BpmActionSecurity` | Spring Bean 反射安全边界（仅放行 `@BpmAction` 标注方法、`BpmAction#execute` 或白名单 Bean） |
| `BpmDataSourceSecurityParam` | 安全参数载体 |

**配置项**（`shengyu.bpm.security.*`，默认值与历史行为一致）：

| 配置 | 默认 | 说明 |
|---|---|---|
| `sql-allowed-tables` | 空（不启用白名单） | 只读 SQL 允许访问的表 |
| `sql-blocked-tables` | system_users 等 6 张敏感表 | 只读 SQL 禁止访问的表 |
| `sql-max-rows` | 500（硬上限 2000） | 只读 SQL 强制行数上限，无 LIMIT 自动追加 |
| `http-allowed-domains` | 空（默认禁内网） | HTTP 外呼域名白名单 |
| `bean-whitelist` | 空（仅 @BpmAction） | Bean 反射白名单 |

业务侧 `BpmDataSourceServiceImpl` 仅保留 CRUD 与编码唯一性校验，执行统一委托 core 引擎；
原 `framework/bpm/security` 包的两个工具类已删除，导入统一为 core 包。

## 4. 强制归档（新增 RuntimeService.forceArchive）

- core：`RuntimeService.forceArchive(instanceId[, currentBpmTask], creator, isMonitor)` —— 自动通过全部在途任务并按「审批完成」正常归档实例（区别于 terminate 的「强制终止」）。
- 业务：监控页新增操作（`POST /bpm/process-instance-monitor/force-archive/{instanceId}?reason=`），必须填写原因并记入干预审计（`MONITOR_FORCE_ARCHIVE`）。
- 督办：监控页复用既有 `POST /bpm/process/task/urge/{instanceId}`（站内信模板 `bpm-task-urge`，60 分钟冷却）。

## 5. 流程分组管理员（按分组授权）

- `sy_bpm_process_category` 新增 `admin_ids`（逗号分隔用户 ID；为空 = 不限制，保持原行为）。
- 校验入口：`IBpmProcessCategoryService.checkCategoryAdminAccess(categoryId, userId)`，
  已挂接 `saveDto`（流程定义保存）与 `updateProcessInfo`（分类变更）；超级管理员直接放行。
- 界面：流程模型管理页每个分组头部新增「分组管理员」按钮（人员多选），分组列表接口回显 `adminIds/adminNames`。

## 6. @BpmAction 动作声明（已有能力，说明归档）

```java
@BpmAction(code = "leave_deduct", name = "扣减假期",
    inputParams = {"userId:员工ID:systemVar:startUserId", "days:请假天数:formField:days"},
    outputParams = {"deducted:是否扣减成功", "days:扣减天数"})
```

- 入参三元组：`参数Key:中文名:建议来源`（来源可为 `formField:<字段Key>` / `systemVar:<变量>`），出参二元组：`Key:中文名`。
- 前端 `/bpm/trigger/actions` 返回 `inputParams/outputParams`，处理器弹窗据此自动生成入参映射行并支持出参一键回写字段。
- 新增动作无需改前端：实现 `@BpmAction` 方法 → 注册为 Bean → 设计器下拉自动出现。

## 7. 升级注意事项（第三方业务系统）

1. 依赖版本：升级到包含本次改动的 starter（当前 1.1.0-SNAPSHOT，本地仓库）；开源前需正式发布。
2. 数据库：`sql/mysql/shengyu-bpm.sql` 已并入 `sql/mysql/shengyu-saas.sql`（唯一基线），
   其中包含「5. 流程分组管理员」ALTER 对应结构与 `bpm-task-created` 通知模板种子；
3. 若业务系统自行实现了 TaskBusinessListener，注意它与 BpmNotifySender 是两个出口：
   前者面向「业务同步处理任务事件」，后者专注「通知渠道」，职责不要混用。
4. 原来 `shengyu.bpm.security.*` 的 @Value 读取方式不变，语义已迁移到 `ShengyuBpmProperties.Security`。
