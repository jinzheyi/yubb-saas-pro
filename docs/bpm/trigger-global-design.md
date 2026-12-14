# BPM「触发器（Trigger）」全链路调研及全局设计实施文档

> **文档定位**：针对工作流中的「触发器节点（`trigger.vue` / `TaskType.trigger(7)` / `FlowTaskTrigger.java`）」进行前后端全链路代码级核查，剖析当前存在的并发死锁、上下文丢失、调度断链与反人类配置体验等致命缺陷，对标 **泛微（Weaver ESB / 集成中心 / 动作流）** 给出可落地的企业级重构设计方案。
>
> **关联上下文（防断档必读）**：
> - 全局总览与共享契约：[README.md](./README.md)
> - 共用 `BpmTimerTaskJob` 定时调度器的延迟等待节点设计：[delay-and-route-global-design.md](./delay-and-route-global-design.md)

---

## 一、大厂（泛微 / 飞书 / 钉钉）如何设计流程触发器？

在泛微 e-cology（ESB 动作流 / 流程节点后附加动作）与飞书/钉钉连接器中，「触发器」的核心定位是 **“流程流转到特定节点时，以零代码/低代码方式与内外部业务系统发生数据交互”**，而非让用户手写 Java 类名：

1. **三类标准动作源（面向业务实施，零代码配置）**
   - **Webhook / HTTP 接口调用**：可视化配置 URL、请求方法（GET/POST/PUT）、Headers、鉴权方式（Bearer / HMAC 签名 / API Key）、超时时间与参数映射（从主表单字段 / 流程变量拖拽映射，无需手写 JSON）。
   - **内置系统动作 / 业务连接器（Bean 注册表）**：后端通过注解（如 `@BpmTriggerAction(code, name, paramSchema)`）暴露标准业务动作（如「创建销售出库单」「扣减库存」「同步财务凭证」「发送企微/钉钉群机器人通知」），前端下拉选择动作名称并填写可视化的中文参数表单。
   - **内部数据回写**：将外部接口返回的 JSON 字段（如 `$.data.orderNo`）自动回写到流程表单字段或流程变量，供后续节点展示或条件分支使用。
2. **同步阻塞 vs 异步解耦策略**
   - **同步调用（阻断式）**：必须等外部接口返回成功才推进下一节点；失败时支持「阻断流程并提示」「自动重试 N 次」或「走异常补偿分支」。
   - **异步调用（非阻断式）**：投递至可靠消息队列/任务表后立即推进流程，后台带退避重试与死信告警。
3. **可观测性与审计（触发日志台账）**
   - 每次触发均有独立执行日志（请求地址、入参、出参、HTTP 状态码、耗时、错误信息），支持在「流程监控」中一键**手动重试失败的触发器**。

---

## 二、现有前后端全链路调研与缺陷剖析

### 2.1 全链路现状图

```mermaid
flowchart TD
    F1["1. 前端设计: trigger.vue<br/>• 强制手写 JSON 执行参数<br/>• 强制手写 Java 全限定类名 (默认 '')<br/>• 支持立即执行(1) / 延迟执行(2)"] --> E1
    E1["2. 引擎入口: TaskServiceImpl.executeTaskTrigger (L1602)"] --> E2{"triggerType == 1?"}
    E2 -- "立即执行 (1)" --> E3["NodeModel.executeTrigger (L753)<br/>BUG: extendConfig.trigger 为 '' 时<br/>Class.forName('') 抛异常导致流程崩溃!"]
    E3 --> T1["FlowTaskTrigger.execute<br/>CompletableFuture.runAsync 异步执行"]
    T1 --> T2["HttpUtil.post(url, body)<br/>BUG: 重入锁加锁2次只解1次(死锁)<br/>BUG: 丢失多租户上下文与事务<br/>BUG: 无超时/签名/日志/重试"]
    E2 -- "延迟执行 (2)" --> E4["创建 PerformType.trigger 任务<br/>写入 expireTime 后挂起"]
    E4 -. "调度断链 (缺失)" .-> E5["无定时任务扫描到期触发器<br/>流程永久卡死"]
```

### 2.2 现存致命缺陷清单（源码实锤）

#### A. 前端设计态缺陷（`trigger.vue`）
1. **默认配置必崩溃陷阱**：`trigger.vue` L153 初始化 `extendConfig: { time: '', args: '', trigger: '' }`，默认 `trigger` 为空字符串 `""`。而后端 `NodeModel.java` L759 仅判断 `if (null != _trigger)`（未判空字符串！），导致未填写类名时 `Class.forName("")` 抛出异常并最终触发 `BpmAssert.isFalse(flag, "trigger execute error")`，**直接阻断流程发起或流转**。
2. **交互反人类，实施人员无法使用**：
   - 要求手写 Java 实现类全路径（L79-82）；
   - 要求手写固定格式 JSON（`{"url": "...", "args": {}}`），无法引用表单字段变量（如 `${form.amount}`、`${instance.instanceNo}`），每次触发只能发死参数。
3. **延迟模式回显 Bug**：L160-167 中 `this.nodeConfig?.extendConfig?.time?.split(':')` 同样未处理 `time` 为空或格式不合法的情况。

#### B. 后端核心引擎与业务层缺陷（`FlowTaskTrigger.java` & `TaskServiceImpl.java`）
1. **严重并发死锁 Bug（`FlowTaskTrigger.java` L50-53 & L71）**：
   ```java
   if (lock.tryLock()) {       // 持锁计数 +1 (变为 1)
       try {
           lock.lock();        // 再次加锁，持锁计数 +1 (变为 2)
           ...
       } finally {
           ...
           lock.unlock();      // 仅解锁 1 次，持锁计数变为 1，锁永远不释放！
       }
   }
   ```
   而且 `taskLocks`（`ConcurrentHashMap<Long, ReentrantLock>`）只 `put` 不 `remove`，长期运行会造成**内存泄漏**；且在集群多节点部署下，单机内存锁完全失效。
2. **异步线程丢失多租户与安全上下文（`FlowTaskTrigger.java` L42）**：
   - 直接使用 `CompletableFuture.runAsync(...)`（默认 `ForkJoinPool.commonPool()`），脱离了主线程的 `TenantContextHolder`（租户 ID）与 `SecurityFrameworkUtils`（当前登录用户），也没有 Spring 事务边界保护。
   - 当异步回调 `finish.apply(execution)` 执行 `moveToHisTaskTrigger` 并推进下一节点（创建审批任务、查用户/部门表）时，**会因缺少 `tenantId` 导致多租户 SQL 拦截异常或数据串租户**！
3. **异常吞没与流程卡死**：
   - 在 `asyncExec` 的 `catch` 块中抛出 `throw new ApiException(e)` 后，`finally` 依然无条件执行 `finish.apply(execution)`——即**外部 HTTP 调用明明失败了，流程却依然被当成成功推进到下一节点**，且没有任何失败记录！
4. **HTTP 调用生产级能力缺失**：
   - `HttpUtil.post(url, body)` **无连接/读取超时**（外部接口挂起会拖死线程池）；
   - **无请求签名/鉴权 Header**（注释中写着“免鉴权接口”，生产环境存在严重越权/SSRF 风险）；
   - **无响应结果回写**，外部系统返回的数据无法写回流程变量。
5. **延迟触发器（`triggerType == 2`）调度断链**：
   - `TaskServiceImpl.java` L1617 仅保存了一个带 `expireTime` 的 `PerformType.trigger` 任务，**没有任何定时 Job 扫描到期记录并触发执行**，延迟触发器永远不会触发。

---

## 三、企业级触发器全局重构设计

### 3.1 总体架构设计

```mermaid
flowchart TB
    subgraph Design["1. 设计态重构 (trigger.vue)"]
        D1["触发时机: 立即执行 / 延迟执行 (时长/时刻/表单日期)"]
        D2["动作类型选择 (可视化, 替代手写类名):<br/>① HTTP Webhook 连接器<br/>② 内置业务动作 (动态下拉列表)<br/>③ 站内消息/通知推送"]
        D3["可视化参数映射 + 失败策略 (阻断/重试/忽略) + 出参回写"]
    end

    subgraph Runtime["2. 后端执行引擎 (重构 FlowTaskTrigger + 调度器)"]
        R1["NodeModel.executeTrigger 修复空字符串判断"]
        R2["Quartz/Job 扫描到期延迟触发器 + Redisson 分布式锁"]
        R3["上下文透传包装: 捕获 TenantId + UserId 传入受控线程池"]
        R4["统一执行器 Router:<br/>• HttpTriggerExecutor (超时/HMAC签名/SSRF白名单)<br/>• SpringBeanTriggerExecutor (按 actionCode 路由)"]
        R5["落库触发审计日志表 sy_bpm_trigger_log<br/>支持失败重试队列与人工补偿"]
    end

    Design --> Runtime
```

### 3.2 核心模块详细设计

#### 1. 修复引擎触发解析 Bug（`NodeModel.java`）
- 将 `NodeModel.java` L759 的 `if (null != _trigger)` 改为 `if (FlowObjectUtils.isNotEmpty(_trigger))`（或 `CharSequenceUtil.isNotBlank(...)`），确保未指定自定义 Java 类时稳定走 Spring 容器注入的默认 `FlowTaskTrigger`。

#### 2. 动作注册机制（告别手写类名）
- 定义统一扩展接口 `BpmTriggerActionHandler`：
  - `String getActionCode()`（如 `erp_stock_out`、`crm_contract_archive`、`http_webhook`）
  - `String getActionName()`（中文展示名）
  - `List<ActionParamSchema> getParamSchema()`（入参字段定义，供前端自动生成表单）
  - `TriggerResult execute(TriggerContext context)`
- 新增接口 `GET /bpm/trigger/actions`：后端自动扫描所有 `BpmTriggerActionHandler` Bean 返回给前端 `trigger.vue` 下拉选择。
- **兼容性**：保留对老版本 `extendConfig.trigger`（指定类全名）的支持作为开发者兜底，但前端默认以「动作类型」下拉框为主。

#### 3. 可视化参数映射与模板变量
- `extendConfig` 升级结构：
  ```json
  {
    "time": "5:m",
    "actionCode": "http_webhook",
    "httpConfig": {
      "method": "POST",
      "url": "https://api.example.com/callback",
      "timeoutMs": 5000,
      "headers": [{ "key": "X-App-Id", "value": "shengyu" }],
      "signSecretKey": "xxx"
    },
    "paramMappings": [
      { "targetKey": "orderNo", "sourceType": "formField", "sourceValue": "field_order_no" },
      { "targetKey": "starter", "sourceType": "systemVar", "sourceValue": "startUserId" }
    ],
    "responseMappings": [
      { "jsonPath": "$.data.voucherNo", "targetFormField": "field_voucher_no" }
    ],
    "execMode": "sync",
    "failureStrategy": "block_and_retry",
    "maxRetries": 3
  }
  ```

#### 4. 修复并发锁、多租户上下文与事务边界（`FlowTaskTrigger.java`）
- **移除错误的 `ReentrantLock` 双重加锁与 `ConcurrentHashMap`**：改用 `Redisson` 分布式锁（`RLock lock = redissonClient.getLock("bpm:trigger:" + flwTask.getId())`），仅在 `tryLock` 成功时执行，在 `finally` 中判断 `lock.isHeldByCurrentThread()` 后释放一次。
- **多线程上下文透传**：在提交异步线程前，显式捕获 `tenantId = TenantContextHolder.getTenantId()` 与 `loginUser = SecurityFrameworkUtils.getLoginUser()`，在异步线程内部通过 `TenantUtils.execute(tenantId, ...)` 包裹执行与 `finish.apply(execution)` 回调。
- **失败策略控制**：
  - `execMode = sync`（同步模式）：在当前事务/同步调用链等待 HTTP 或 Bean 执行完成（设超时上限，如 5~10s），若失败且策略为 `block_and_retry`，则**不调用 `finish.apply(execution)`**，保留当前 `BpmTask` 并记录错误原因到 `sy_bpm_trigger_log`，支持后续自动重试或管理员在监控台点击「重试触发」。
  - `execMode = async`（异步模式）：触发投递后立即调用 `finish.apply(execution)` 推进下一节点，同时将执行结果写入 `sy_bpm_trigger_log`。

#### 5. 新增触发器执行日志表（`sy_bpm_trigger_log`）
| 字段 | 类型 | 说明 |
| :--- | :--- | :--- |
| `id` | `bigint` | 主键 |
| `tenant_id` | `bigint` | 租户 ID |
| `instance_id` | `bigint` | 流程实例 ID |
| `task_id` | `bigint` | 触发器任务 ID |
| `node_key` / `node_name` | `varchar` | 节点标识与名称 |
| `action_code` | `varchar` | 动作编码（`http_webhook` 或业务 Bean 编码） |
| `request_url` / `request_body` | `text` | 请求地址与解析后的实际入参 |
| `response_status` / `response_body` | `text` | 响应码与返回体 |
| `exec_status` | `tinyint` | `0-执行中 1-成功 2-失败待重试 3-彻底失败` |
| `retry_count` | `int` | 已重试次数 |
| `error_msg` | `text` | 异常堆栈摘要 |
| `duration_ms` | `int` | 执行耗时（毫秒） |

---

## 四、分阶段实施规划与验收标准

| 阶段 | 核心改造项 | 验收标准 |
| :--- | :--- | :--- |
| **Phase 1（P0 止血与闭环）** | 1. 修复 `NodeModel.executeTrigger` 空字符串崩溃 Bug；<br/>2. 修复 `FlowTaskTrigger` 双重加锁死锁、内存泄漏与多租户上下文丢失；<br/>3. 落地 `BpmTimerTaskJob` 打通「延迟等待」与「延迟触发器」到期自动唤醒；<br/>4. HTTP 调用增加超时控制与安全签名头。 | 立即触发器与延迟触发器均可在多租户集群下稳定执行并推进下一节点，无死锁、无空类名崩溃、无租户上下文丢失报错。 |
| **Phase 2（P1 零代码易用化）** | 1. 后端实现 `BpmTriggerActionHandler` 注册中心与 `/bpm/trigger/actions` 接口；<br/>2. 重构 `trigger.vue`，支持动作下拉选择、可视化的主表单字段入参映射、出参回写及失败策略配置。 | 业务配置人员无需手写 Java 类名与 JSON，即可在界面拖拽/勾选完成 Webhook 或内置业务动作配置。 |
| **Phase 3（P2 可观测与重试补偿）** | 1. 落地 `sy_bpm_trigger_log` 审计表与自动退避重试 Job；<br/>2. 在「流程监控」与「审批详情」中展示触发器执行状态、请求/响应详情及「一键重试」按钮。 | 外部接口异常时有完整日志可查，支持自动重试与人工一键补偿恢复流程。 |
