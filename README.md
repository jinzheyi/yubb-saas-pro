<div align="center">

<h1>圣钰 SaaS Pro</h1>

<p>
  <strong>混合多租户动态多数据源 · JDK 25 + Spring Boot 4 · 自研 BPM 流程引擎 · 钰信企业 IM 与私有化音视频 · 全链路加密 · 插件市场商业闭环</strong>
</p>

<p>
  <a href="https://shengyukj.top/"><img src="https://img.shields.io/badge/Docs-shengyukj.top-4f46e5.svg" alt="Official Docs"></a>
  <img src="https://img.shields.io/badge/JDK-25%2B-blue.svg" alt="JDK 25+">
  <img src="https://img.shields.io/badge/Spring%20Boot-4.2.1-6db33f.svg" alt="Spring Boot 4.2.1">
  <img src="https://img.shields.io/badge/Vue-3.5%20%2B%20Vite%206-42b883.svg" alt="Vue 3.5 + Vite 6">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B.svg" alt="Flutter 3">
  <img src="https://img.shields.io/badge/DB-MySQL%208%20%7C%20PostgreSQL%20%7C%20DM8-00758f.svg" alt="Multi-DB">
  <img src="https://img.shields.io/badge/LiveKit-Private%20RTC-orange.svg" alt="LiveKit">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-blue.svg" alt="Apache-2.0"></a>
</p>

<p>
  <strong>简体中文</strong> | <a href="README_EN.md">English</a>
</p>

<p>
  <a href="https://shengyukj.top/">官网文档</a> ·
  <a href="https://shengyukj.top/guide/explain/experience">在线演示</a> ·
  <a href="https://shengyukj.top/guide/introduce/commercial">商业授权与证书查验</a> ·
  <a href="https://gitee.com/jinzheyi/yubb-saas-pro/issues/IBKEPM">已登记使用单位</a>
</p>

</div>

---

## 为什么做这套系统

做企业级 SaaS 产品或给客户交付私有化项目，最耗时、最容易返工的不是行业业务本身，而是底层的五块硬骨头：**多租户隔离、复杂审批流、企业内部 IM 与音视频、接口与落库安全、按模块售卖的插件体系**。

**圣钰 SaaS Pro** 把这五块放进了同一套身份体系与同一套工程里：

- **平台运营端**（Vue 3）负责租户、套餐、插件上架审核与 App 版本分发；
- **租户管理端**（Vue 3）负责组织权限、自研 BPM 审批流、插件订阅与 IM 审计；
- **钰信客户端**（Flutter Android / iOS / Web）直接复用租户通讯录，实现单聊群聊、群文件预览与私有化音视频通话；
- **底层核心库** `shengyu-core`（20 个 Starter 模块，全面升级 **JDK 25 + Spring Boot 4.2.1**）独立沉淀并发布至 Maven 中央仓库（`io.github.jinzheyi:shengyu-core:2.0.0`），业务仓库保持清晰边界，适合直接二次开发与长期私有化交付。

---

## 五大核心能力

### 1. 真·多租户架构 & 混合动态多数据源治理

不是在表里加一列 `tenant_id` 了事，本项目从前端入口到缓存、数据库路由和异步任务做了全链路物理与逻辑隔离：

- **双端物理拆分**：平台端（`shengyu-ui-platform-vue3` → `/platform-api`，`@ps.hasPermission`）与租户端（`shengyu-ui-admin-vue3` → `/admin-api`，`@ss.hasPermission`）彻底分治；移动端与钰信走 `/app-api`。
- **混合多租户动态多数据源**：大厂级四档隔离策略自由组合——**共享池（`SHARED_POOL`） / Cell 分片池（`CELL_POOL`） / 独立库主从读写分离（`DEDICATED_DB`） / 客户远端托管库（`REMOTE_DEDICATED`，支持直连 / SSL / SSH 隧道）**；原生兼容 **MySQL 8 + PostgreSQL + 国产达梦 DM8**；平台端可视化支持**一键探活、建表与基线数据初始化、动态热重载、防误降级护栏与反向回迁清理闭环**。
- **数据、缓存与异步透传**：`shengyu-spring-boot-starter-biz-tenant` 通过 MyBatis-Plus 自动拼接 `tenant_id`（`platform` / `tenant` / `infra` 等全局前缀自动豁免）；`TenantRedisCacheManager` 自动追加 `:<tenantId>` 键后缀；MQ 与 `@TenantJob` 定时任务自动维护租户上下文。
- **租户级深度治理与全链路国际化**：支持租户套餐菜单集、最大席位配额（`account_count`）、**租户级独立三方社交登录（钉钉/企业微信，三级兜底）**、OAuth2 客户端租户级覆盖、平台参数热生效（`infra_config` 无需重启）、单账号（`system_saas_user`）多企业安全切换，以及前后端联动**中/英全链路国际化（菜单树 + 服务端错误码 + 字典 + 页面）与深色主题**。

| 平台运营后台 | 租户与套餐治理 |
| :---: | :---: |
| ![平台运营后台](docs/images/screenshots/platform-dashboard.png) | ![租户管理](docs/images/screenshots/platform-tenant.png) |

---

### 2. 自研 BPM 流程引擎

流程内核独立沉淀在 `shengyu-spring-boot-starter-bpm`，业务层位于 `shengyu-module-bpm`（30 张 `sy_bpm_*` 表），专为国内企业复杂审批与高可靠补偿场景打造：

- **四步可视化建模**：基础信息 → 表单设计 → 流程画布 → 扩展配置，支持串/并行会签、或签、条件分支、延迟节点、多种驳回策略、转办委托、套打模板及四类动态数据源（字典 / SQL / HTTP / Spring Bean）。
- **多维审批矩阵**：`BpmMatrixRuleEngine` 按业务规则与组织维度版本化路由审批人，每次命中写入 `BpmMatrixHitLog` 审计日志。
- **工作日历与超时治理**：支持租户级节假日与调休工作日历（`sy_bpm_work_calendar`），定时扫描临近提醒并执行超时自动通过、自动拒绝、升级主管或自动转办。
- **触发器 Outbox 补偿**：支持无代码字段回写（`set_field`）、`@BpmAction` Bean 与 HTTP 回调；异步触发先落 `PENDING` 状态 Outbox 记录（带幂等键）再投递，失败退避重试、超限入死信监控，进程重启不丢事件。
- **AI 审单、热编辑与 OpenAPI**：支持接入自建模型生成审批摘要与智能路由（带人工兜底降级）、运行态模型热编辑，以及基于 `HMAC-SHA256` 签名防重放的 `/open-api/bpm/**`。

| 可视化流程设计器 | 流程监控中心 |
| :---: | :---: |
| ![流程设计器](docs/images/screenshots/bpm-designer.png) | ![流程监控中心](docs/images/screenshots/bpm-monitor.png) |

<details>
<summary>展开查看：审批办理中心界面</summary>

![审批办理中心](docs/images/screenshots/bpm-center.png)

</details>

---

### 3. 钰信企业 IM 与私有化音视频

业务内置于 `shengyu-module-system`，传输层基于 `shengyu-spring-boot-starter-websocket`（Netty 4.1 + Protobuf，默认端口 `9000 /ws`），客户端为 Flutter 工程（`shengyu-ui-admin-flutter`，覆盖 Android / iOS / Web）：

- **组织即通讯录**：直接消费租户端部门、成员与权限边界，切换企业时通讯录与会话列表同步切换。
- **完整企业协同**：单聊/群聊、未读角标、已读回执、消息撤回（成员 120s / 管理员 24h）、引用回复、逐条/合并转发、@ 提及、消息收藏、全局搜索、群文件与 `kkFileView 4.4.0` 在线预览。
- **自研呼叫控制面 + 私有化 LiveKit 媒体面**：呼叫状态机（发起/响铃/接听/拒接/取消/超时/挂断/群通话）由服务端统一控制，数据库条件更新防多端并发接听冲突，呼叫事件走事务 Outbox 防“幽灵来电”；LiveKit 仅承载音视频流与 ICE/TURN，可完全部署在客户内网。
- **离线、缓存自愈与跨端**：内置 Drift（SQLite）本地缓存、**服务端 `dataEpoch` 版本自愈与切库/清库 WebSocket 实时强清指令**、多设备会话管理与互踢、可选 FCM 离线推送，支持中/英/日/韩四语。

![钰信移动协作与音视频通话](docs/images/product/yuxin-call-collaboration.png)

| 会话列表 | 多企业切换 | 对话页 | 语音通话 | 视频通话 |
| :---: | :---: | :---: | :---: | :---: |
| ![会话列表](image1.png) | ![企业切换](image2.png) | ![对话页](image3.png) | ![语音通话](image4.png) | ![视频通话](image5.png) |

---

### 4. 全链路加密防护

面向对抓包代理、重放攻击和数据库落库安全有要求的私有化项目，代码内实际落地了三层可按需开关的加密机制：

```text
Layer 1 · App / IM 动态传输加密（ApiSecurityTransportFilter）
  客户端 ── RSA-2048-OAEP (SHA-256) 握手 ──> 服务端签发 256-bit AES 会话密钥（Redis 托管，TTL 24h）
  报文加密：AES-256-GCM (12B IV + 128-bit Tag + AAD) + Encrypt-then-MAC (HMAC-SHA256)
  防重放：60s 时间窗 + Redis 一次性 Nonce；密钥过期返回 499 + X-Sec-Rekey 静默重协商

Layer 2 · Web 注解级接口加密（@ApiEncrypt + ApiEncryptFilter）
  敏感管理端接口按需声明 AES / RSA 请求响应加密，不影响普通接口与 Swagger 调试

Layer 3 · 数据库字段透明加密（MyBatis EncryptTypeHandler）
  敏感业务列落库自动 AES 加密、读取自动解密，业务 Service 代码零侵入
```

Flutter Release 包同时支持禁代理直连、仅信任系统 CA、证书指纹固定（TLS Pinning）以及 Android R8 + Dart 符号混淆。

---

### 5. 插件市场商业闭环

把可售卖的行业能力从通用底座拆成独立插件，打通「平台定价上架 → 租户下单审核 → 运行时拦截 → 到期自动停用」全流程：

- **平台运营**：维护插件编码（`PlugAppSnEnum`）与**半年（180 天）/ 按年（365 天）/ 永久**三档定价；区分「下架停售（老租户继续用）」与「全局停用（全量即时止损）」。
- **租户下单与灵活授权**：租户浏览下单（`plug_order`）、驳回重提（`/commit`），平台审核生效至 `plug_tenant`，同时支持平台直接赠送或试用授权。
- **运行时校验与到期治理**：动态菜单合成与 `@ss.hasPermission` 通过 `PluginAccessChecker`（30 秒本地快照缓存，状态变更即时失效）拦截未授权或已过期访问；每日定时任务（`PlugExpireRemindJob` / `PlugExpireJob`）自动发送提醒并在到期后停用。

![租户工作台与插件应用入口](docs/images/screenshots/tenant-dashboard.png)

---

## 系统架构与技术栈

```text
平台管理端 (Vue 3, :8081) ─┐
租户管理端 (Vue 3, :8080) ─┼─ HTTPS (/platform-api, /admin-api, /app-api) ─> shengyu-server (:48080)
钰信客户端 (Flutter)      ─┤                                                    ├─ shengyu-module-platform
第三方系统 (/open-api/bpm)─┤                                                    ├─ shengyu-module-system (含 IM / 插件 / 传输加密)
                          │                                                    ├─ shengyu-module-bpm (自研工作流引擎)
                          │                                                    ├─ shengyu-module-infra (文件 / 任务 / 日志)
                          │                                                    └─ shengyu-core (20 个独立 Starter)
                          └─ Netty WebSocket + Protobuf (:9000 /ws) ─────────> 实时消息与呼叫信令

基础依赖：MySQL 8.0 (兼容 DM8 / Kingbase / OpenGauss) · Redis 6 · LiveKit · kkFileView 4.4.0 (:48090)
```

| 层次 | 核心技术 |
| --- | --- |
| 后端 | JDK 25+ · Spring Boot 4.2.1 · Spring Security 7 · MyBatis-Plus 3.5.16 · Dynamic-DataSource 4.3 · Redisson · Lock4j · Netty 4.1 · Protobuf · Quartz · FastExcel · Knife4j |
| Web 前端 | Vue 3.5 · TypeScript 5.8 · Vite 6.4 · Element Plus 2.14 · Pinia 3 · UnoCSS · ECharts · LogicFlow · Monaco Editor |
| 钰信客户端 | Flutter 3.x (Dart 3.11) · Riverpod · GoRouter · Dio · Drift (SQLite) · PointyCastle · LiveKit Client · CallKit · FCM |

---

## 快速开始

### 环境要求

- JDK 25+、Maven 3.9+
- MySQL 8.0+（多数据源同时兼容 PostgreSQL 15+ / 达梦 DM8）、Redis 6.0+
- Node.js 22+、pnpm 9+
- Flutter stable（仅运行或打包钰信客户端时需要）

### 本地源码启动

```bash
# 1. 克隆仓库并导入唯一数据库基线（150 张表，已包含动态多数据源治理表、30 张 BPM 表与完整基线数据）
git clone https://gitee.com/jinzheyi/yubb-saas-pro.git
cd yubb-saas-pro
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS \`shengyu-saas\` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -u root -p shengyu-saas < sql/mysql/shengyu-saas.sql

# 2. 修改 shengyu-server/src/main/resources/application-local.yaml 中的 MySQL / Redis 配置后启动后端
mvn clean package -DskipTests
java -Xms512m -Xmx2048m -jar shengyu-server/target/shengyu-server.jar --spring.profiles.active=local
```

另开终端启动两个 Vue 3 管理端：

```bash
# 租户管理端（/admin-api）
cd shengyu-ui/shengyu-ui-admin-vue3 && pnpm install && pnpm front

# 平台管理端（/platform-api）
cd shengyu-ui/shengyu-ui-platform-vue3 && pnpm install && pnpm front
```

启动钰信 Flutter 客户端（默认直连线上演示后端 `apisaas.shengyukj.top`，本地联调显式传入 `IM_ENV=local` 即可）：

```bash
cd shengyu-ui/shengyu-ui-admin-flutter && flutter pub get

# 直接体验线上演示环境
flutter run

# 连接本机或局域网后端联调
flutter run --dart-define=IM_ENV=local --dart-define=LOCAL_HOST=192.168.1.10

# 私有化客户一键替换自有域名打包 Release APK（无需改源码）
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols \
  --dart-define=PROD_HOST=api.your-domain.com
```

### Docker Compose 一键启动

```bash
mvn clean package -DskipTests
docker compose --env-file docker.env up -d --build
# 可选：启动私有化 LiveKit 音视频服务
cd deploy/livekit && docker compose up -d
```

容器默认端口：租户端 `8080` · 平台端 `8081` · 钰信 Web `8082` · 后端 `48080` · IM WebSocket `9000` · kkFileView `48090`。详见 [`Docker-HOWTO.md`](Docker-HOWTO.md) 与 [服务器部署指南](https://shengyukj.top/guide/explain/server-deploy)。

---

## 在线体验与初始账号

### 线上演示入口（全站 HTTPS）

| 入口 | 地址 | 体验账号 |
| --- | --- | --- |
| 官方文档与授权查验 | https://shengyukj.top/ | 公开访问 |
| 租户管理端 | https://saas.shengyukj.top/ | 管理员：`demo@shengyukj.top` / `123456`<br/>成员号：`user1@shengyukj.top` / `123456` |
| 钰信 Flutter Web | https://im.shengyukj.top/ | 与租户端共用上述账号（演示企业：`圣钰科技演示企业`） |
| 平台管理端 | https://saasadmin.shengyukj.top/ | 只读体验：`demo` / `123456`（写操作与敏感密钥自动脱敏保护） |

> 使用 `demo@shengyukj.top` 与 `user1@shengyukj.top` 两个账号即可完整体验双人审批流转、单聊/群聊、已读回执与音视频通话。演示库会定期清空，请勿上传敏感资料。

### 钰信 Android 安装包

- 最新正式版下载与 SHA-256 校验值请见官网 [快速体验](https://shengyukj.top/guide/explain/experience) 页面。
- 安装后可在「设置 → 关于钰信 → 检查更新」直接体验应用内版本更新。

### 自部署初始账号

导入 `sql/mysql/shengyu-saas.sql` 后默认内置账号（**上线前务必修改密码**）：
- 平台管理端：`admin` / `admin123`
- 租户端与钰信：`demo@shengyukj.top` / `123456`、`user1@shengyukj.top` / `123456`
- 文件存储默认 `domain` 为 `http://127.0.0.1:48080`，公网部署请在「基础设施 → 文件配置」改为实际域名或对象存储；邮箱 SMTP、短信、LiveKit 密钥均已脱敏。

---

## 开源与商业授权

- **社区开源版（Apache-2.0）**：完整开放 `yubb-saas-pro` 四端业务源码与唯一 SQL 基线；底层 `shengyu-core` 中央仓依赖免 Token 即可社区模式启动（多租户、钰信 IM、全链路加密、插件市场与基础 BPM 均完整可用）。
- **商业授权与私有化交付**：提供离线 `ECDSA P-256` 商业 Token（解锁审批矩阵、动态数据源、AI 审单、热编辑、OpenAPI 与多租户配额，零外网依赖）、`shengyu-core` 全套无混淆源码买断及私有化实施定制。

版本对比、14 天全功能免费试用与在线证书真伪查验，请见 [商业授权与查验](https://shengyukj.top/guide/introduce/commercial)。

## 社区已登记使用单位

已有 **20+ 家企业与开发者** 在 Gitee 登记使用（含泰豪软件、浙江子不语电商、江西小手软件、华云天下、博微新技术、北京颐和盛景等）。如果你的团队正在使用或评估本项目，欢迎在 [Gitee 登记贴 #IBKEPM](https://gitee.com/jinzheyi/yubb-saas-pro/issues/IBKEPM) 留言登记。

---

## 开源协议与合规说明

- 本项目采用 [Apache License 2.0](LICENSE)。使用、修改或再分发请保留许可证、版权声明及变更说明；Apache-2.0 不授予「圣钰」「钰信」商标与品牌素材的商业使用权。
- 本项目定位为组织内部管理与互联网协同软件，不提供运营商网络接入、电话号码资源或公共电话服务，完整责任边界请见 [《合规使用与责任边界说明》](https://shengyukj.top/guide/explain/compliance-notice)。

## 联系与支持

- 官网：https://shengyukj.top/
- Gitee：https://gitee.com/jinzheyi/yubb-saas-pro
- GitHub：https://github.com/jinzheyi/yubb-saas-pro
- 邮箱：`jin_zheyicn@qq.com` · 微信：`jinzheyi_yyds`

[![Star History Chart](https://api.star-history.com/svg?repos=jinzheyi/yubb-saas-pro&type=Date)](https://star-history.com/#jinzheyi/yubb-saas-pro&Date)
