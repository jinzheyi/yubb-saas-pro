# Changelog

All notable changes to **Shengyu SaaS Pro (`yubb-saas-pro`)** will be documented in this file.

## [v1.1.0] - 2026-12-21

### Added
- **自研 BPM 流程引擎业务模块 (`shengyu-module-bpm`)**：
  - 四步可视化建模（基础信息 → 表单设计 → 流程画布 → 扩展配置）、串/并行会签、或签、多种驳回策略、转办委托与套打模板。
  - 版本化多维审批矩阵（`BpmMatrixRuleEngine`）与命中审计日志（`BpmMatrixHitLog`）。
  - 租户级工作日历（`sy_bpm_work_calendar`）与超时治理（临近提醒、超时自动通过/拒绝/升级主管/自动转办）。
  - 触发器 Outbox 补偿机制与死信监控、AI 审单降级、运行态模型热编辑及 HMAC-SHA256 签名防重放 OpenAPI（`/open-api/bpm/**`）。
  - 接入 `shengyu-core` 离线 ECDSA P-256 商业授权守卫与授权状态查询接口（`BpmLicenseController`）。
- **钰信 Flutter 客户端 (`v1.0.3+4`)**：
  - 重构 `app_config.dart` 环境切换机制：默认直连生产域名，Release 构建强制走生产环境；新增 `--dart-define=PROD_HOST` 支持私有化一键换域名、`--dart-define=IM_ENV=local` 本地联调。
  - 新增扫码登录 Web 端确认页与企业切换支持。
- **插件市场商业闭环**：
  - 平台端支持半年/按年/永久阶梯定价、下架停售与全局停用两级控制；租户端支持下单、驳回重提与自管理。
  - 运行时 30 秒本地快照缓存拦截（`PluginAccessChecker`）及每日到期提醒与自动停用任务（`PlugExpireRemindJob` / `PlugExpireJob`）。
- **全链路三层加密防护**：
  - App/IM 动态 RSA-2048-OAEP 握手 + AES-256-GCM + HMAC-SHA256 + 60s/Nonce 防重放、`@ApiEncrypt` 注解级报文加密与 MyBatis `EncryptTypeHandler` 字段透明加密。
- **数据库唯一基线**：合并全部历史增量与 30 张 `sy_bpm_*` 表至单一初始化脚本 `sql/mysql/shengyu-saas.sql`（共 147 张表）。

### Fixed
- 多轮深度审计修复 BPM 引擎核心、后端业务层及 `admin-vue3` 前端流程/表单设计器缺陷。
- 修复钰信客户端 `qr_login_confirm_page.dart` 中 `TenantListItemDto` 引用问题，锁定 `mobile_scanner: 7.4.0` 解决 Android Release 编译兼容问题。

### Docs
- 重构中英文 `README.md` / `README_EN.md`，按五大核心亮点分组展示最新运行界面。
- 官网 `shengyukj.top` 全面改版，新增中英文五大核心模块独立菜单、交互式首页与 WebCrypto ECDSA 离线授权查验中心。

---

## [v1.0.0] - 2026-09-01

### Added
- 初始发布圣钰 SaaS Pro：平台运营端、租户管理端、钰信 Flutter 客户端（Netty + Protobuf + 私有化 LiveKit 音视频）与统一服务端。
