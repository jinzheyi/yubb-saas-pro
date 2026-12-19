# 流程引擎 W5 ~ W10 波次实施报告

> 日期：2026-12-18　范围：W5（可靠性）、W6（矩阵规则中心）、W7/W8（前端与表单设计器）、W9（可观测性与门禁）、W10（shengyu-core 1.1.0 抽取）
> 总清单：`engine-enterprise-refactor-master-plan-2026-12-18.md`　端到端冒烟：`engine-e2e-smoke-checklist-2026-12-18.md`　Core 契约：`core-1.1.0-bpm-contract.md`

## 1. 波次完成情况

| 波次 | 条目 | 结果 | 关键落地 |
| --- | --- | --- | --- |
| W5 | REL-01/02/04/06/07/08/09、FORM-02 | ✅ | 触发器 Outbox 持久化与幂等键、退避重试与死信、Redisson 分布式锁、租户上下文隔离、审批提交并发防护、postHandlers 补齐（jump/appendNode/transfer/terminate/revoke）、审批页提交前执行 `validateEnhance` |
| W6 | RULE-01~07 | ✅ | 矩阵唯一约束与保存前唯一校验、按 `matrixCode` 缓存及变更失效、矩阵命中日志（新表）、版本快照与回滚、条件组 AND/OR、删除前引用强校验、服务端配置完整性校验 |
| W7 | FE-01~09 | ✅ | 统一 `ConditionBuilder`、创建页/监控页共用流程编辑器、旧版触发器兼容模式默认折叠、审批详情恢复回退/加签、字段权限按字段 id 递归过滤、画布体检红点与侧栏定位、适应画布/缩放/搜索、节点删除确认与撤销重做、审批人/路由字段下拉统一 |
| W8 | FE-10~16、FORM-03/06/07/08 | ✅ | 监控筛选与审计字段级 diff、版本结构 diff 与变更说明、监控可编辑基础信息、`processKey` 折叠与死代码清理、转办代理冲突校验、审批中心筛选与超时红标、票签/抄送角色部门配置开放；表单 JS 真沙箱、撤销重做/搜索/复制、常用格式校验与自定义文案、模板引用次数与引用保护 |
| W9 | OBS-01~05、TEST-03/04/05 | ✅ | 指标扩展（在途逾期/超时结束/触发器成功率与死信/自动通过率/平均耗时分钟口径）与口径 tooltip；节点耗时/瓶颈 Top3 与详情；审计补 `hook_type/trace_id`、触发器补 `trace_id`、`/trace/{traceId}` 串联查询；7 日趋势与积压告警 banner；可配置监控告警（节流 + 站内信 + 审计）；端到端冒烟清单；一键门禁 `scripts/ci-bpm-gate.sh`；静态检查与 SFC 校验脚本 |
| W10 | CORE-01~08 | ✅ | core 1.1.0：`BpmOrgSpi`/`BpmDictProvider`/`BpmDataSourceRegistry`/`BpmTriggerScanSpi`；`BpmAction`/`BpmTriggerActionHandler` 上移 `core.hook` + Outbox 运行时（幂等/退避/死信/崩溃恢复）；内核驱动生命周期钩子/节点前后置处理器/超时升级（`spi.biz-driven` 开关）；`ProcessModelValidator`/`ProcessSimulator` 下沉；可选 `BpmScheduler`；版本 1.1.0 与 `flowLong*` 命名清理、README/NOTICE 更新 |

## 2. 验证结果

| 项 | 结果 |
| --- | --- |
| core 单测（`shengyu-spring-boot-starter-bpm`） | 10 tests（新增 `BpmCore110FeaturesTest` 4 例 + 既有 6 例），0 failures / 0 errors |
| core 安装 | `mvn -o install -DskipTests` 成功，本地仓库已生成 `1.1.0` |
| 业务后端单测（`shengyu-module-bpm-biz`，依赖 core 1.1.0） | **49 tests，0 failures，0 errors** |
| 前端纯逻辑测试（`scripts/bpm-utils.test.mjs`） | **28 passed，0 failed** |
| SFC 校验（`scripts/sfc-check.mjs`） | **201 文件，BAD 0** |
| 静态检查（`scripts/bpm-static-check.sh`） | 4 项全部 OK（console.log / v-if=false / 乱码 / 后端 printStackTrace） |
| 前端生产构建 | `vite build --mode prod --outDir dist-gate` → **Build successful** |

## 3. W10 关键设计说明

1. **内核驱动 SPI 与业务兼容**：`BpmContext.applyBeforeSubmit` / `applyPostHandlers` / `createTask` 前置处理器 / `BpmEngineScheduler.remind()` 超时升级为内核调用点；业务侧已在监听器/服务按业务语义驱动，配置 `shengyu.bpm.spi.biz-driven=true` 避免重复执行。第三方系统保持默认 `false` 即可自动获得 SPI 驱动。
2. **Hook Outbox**：核心 `DefaultBpmHookRuntime` 提供幂等提交、指数退避（30s 起，上限 1h）、最大重试（默认 5 次）死信、执行中超时补偿；存储与执行分别通过 `BpmHookLogStore`/`BpmHookDispatcher` 由业务接入。
3. **数据源解耦**：`BpmDataSourceRegistry` 内置 DICT 类型委托 `BpmDictProvider`，业务新增 `BpmDictProviderImpl` 适配 `platform_dict_data`，`BpmDataSourceServiceImpl.execDict` 不再硬编码表名。
4. **模型校验同源**：业务 `checkProcessModel` 追加调用 core `ProcessModelValidator`，与设计器规则一致；`ProcessSimulator` 支持按变量预演分支与处理人。
5. **调度器**：core `BpmScheduler` 由 `shengyu.bpm.scheduler.enabled=true` 开启（默认关闭）；业务继续使用 `BpmTimerTaskJob` 并实现 `BpmTriggerScanSpi`，避免双扫描。
6. **命名合规**：core 源码 `flowLongContext/flowLongIdGenerator/flowLongEngine/flowLongExpression` 全部改名为 `bpm*`（170 处），移除 `flowlong.version` 属性；业务侧历史字段 `flowLongEngine` 暂保留以兼容既有测试反射字段名。

## 4. 遗留事项（未纳入本轮完成）

- SEC-07：core `SpelBpmExpression` 危险类型（`T()`、`Runtime`、`ProcessBuilder` 等）加固。
- SEC-08：附件上传类型/大小服务端校验与下载鉴权。
- FORM-04/05/09/10：字段 key 重复/非法校验与语义化、字段候选去噪分组、移动端预览与模板分页。
- CORE-04 后续：业务 `BpmTimerTaskJob` 可逐步迁移为 core 调度器 SPI 驱动（当前双轨、默认关闭 core 调度器）。
- 业务侧 `flowLong*` 字段命名清理（需同步调整测试反射字段名，建议单独提交）。

## 5. 建议后续动作

1. 在具备数据库/Redis 的环境按 `engine-e2e-smoke-checklist-2026-12-18.md` 执行端到端冒烟并回填结果。
2. 将 `scripts/ci-bpm-gate.sh` 接入 CI 流水线（可设 `SKIP_BUILD=1` 用于快速检查）。
3. 对 `shengyu-core` 1.1.0 提交独立版本 tag，并补齐 core 的发布清单校验。
