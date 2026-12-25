<div align="center">

<h1>Shengyu SaaS Pro</h1>

<p>
  <strong>Hybrid Multi-Tenant Dynamic DataSources · JDK 25 + Spring Boot 4 · Self-Built BPM Engine · Yuxin Enterprise IM & Private LiveKit RTC · Full-Link Encryption · Plugin Marketplace</strong>
</p>

<p>
  <a href="https://shengyukj.top/en/"><img src="https://img.shields.io/badge/Docs-shengyukj.top-4f46e5.svg" alt="Official Docs"></a>
  <img src="https://img.shields.io/badge/JDK-25%2B-blue.svg" alt="JDK 25+">
  <img src="https://img.shields.io/badge/Spring%20Boot-4.2.1-6db33f.svg" alt="Spring Boot 4.2.1">
  <img src="https://img.shields.io/badge/Vue-3.5%20%2B%20Vite%206-42b883.svg" alt="Vue 3.5 + Vite 6">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B.svg" alt="Flutter 3">
  <img src="https://img.shields.io/badge/DB-MySQL%208%20%7C%20PostgreSQL%20%7C%20DM8-00758f.svg" alt="Multi-DB">
  <img src="https://img.shields.io/badge/LiveKit-Private%20RTC-orange.svg" alt="LiveKit">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-blue.svg" alt="Apache-2.0"></a>
</p>

<p>
  <a href="README.md">简体中文</a> | <strong>English</strong>
</p>

<p>
  <a href="https://shengyukj.top/en/">Documentation</a> ·
  <a href="https://shengyukj.top/en/guide/explain/experience">Live Demo</a> ·
  <a href="https://shengyukj.top/guide/introduce/commercial">Commercial & License Verifier</a> ·
  <a href="https://gitee.com/jinzheyi/yubb-saas-pro/issues/IBKEPM">Registered Users</a>
</p>

</div>

---

## Why Shengyu SaaS Pro

When building a multi-tenant SaaS product or delivering private enterprise deployments, the hardest 6–12 months are rarely the vertical domain logic—they are the five foundational pillars you cannot skip: **multi-tenant isolation, complex approval workflows, enterprise IM & audio/video calls, end-to-end security, and a monetizable plugin marketplace**.

**Shengyu SaaS Pro** ships all five inside one unified codebase and one identity boundary:

- **Platform Console** (`Vue 3.5`): manages tenants, packages, plugin listings & order reviews, OAuth2 overrides, and mobile app releases.
- **Tenant Console** (`Vue 3.5`): manages org charts, RBAC & data scope, self-built BPM workflows, plugin subscriptions, and IM audit logs.
- **Yuxin Client** (`Flutter 3` for Android / iOS / Web): consumes your tenant org chart directly for 1v1/group chat, file previews, and private LiveKit calls.
- **Core Library** (`shengyu-core`, 20 Spring Boot 4 Starters on **JDK 25+**): cleanly separated from business modules (`io.github.jinzheyi:shengyu-core-bom:2.0.0`) for maintainability and private delivery.

---

## Five Core Capabilities

### 1. True Multi-Tenant Architecture & Hybrid Dynamic DataSources

Isolation is enforced across UI apps, API routes, Spring Security expressions, dynamic DB routing, SQL queries, Redis keys, message queues, and scheduled jobs:

- **Physical App & Route Split**: Platform Console (`/platform-api`, `@ps.hasPermission`) and Tenant Console (`/admin-api`, `@ss.hasPermission`) are completely separated; mobile & IM use `/app-api`.
- **Hybrid Multi-Tenant Dynamic DataSources**: Four isolation tiers — **Shared Pool (`SHARED_POOL`), Cell Sharding Pool (`CELL_POOL`), Dedicated Master-Slave Read/Write Split (`DEDICATED_DB`), and Customer Remote Hosted DB (`REMOTE_DEDICATED`, Direct / SSL / SSH Tunnel)** — supporting **MySQL 8, PostgreSQL, and Dameng DM8** with visual health probes, schema & seed initialization, hot reload, downgrade guardrails, and reverse migration cleanup.
- **Automatic Data & Cache Isolation**: `shengyu-spring-boot-starter-biz-tenant` appends `tenant_id` via MyBatis-Plus (`platform`/`tenant`/`infra` prefixes exempted), appends `:<tenantId>` to Spring Cache keys, and propagates tenant context across MQ and `@TenantJob`.
- **Enterprise Governance & Full-Stack i18n**: Platform-managed menu packages, seat quotas (`account_count`), **per-tenant DingTalk/WeCom OAuth client overrides with 3-tier fallback**, live-reloaded `infra_config` operational parameters, seamless multi-company switching (`system_saas_user`), and end-to-end **ZH/EN i18n (menus + backend error codes + dicts + UI) with refined dark/light themes**.

| Platform Operations Console | Tenant & Package Governance |
| :---: | :---: |
| ![Platform Dashboard](docs/images/screenshots/platform-dashboard.png) | ![Tenant Management](docs/images/screenshots/platform-tenant.png) |

---

### 2. Self-Built BPM Workflow Engine

Kernel in `shengyu-spring-boot-starter-bpm`, business layer in `shengyu-module-bpm` (30 `sy_bpm_*` tables):

- **4-Step Visual Modeling**: Form builder, flow canvas, sequential/parallel countersign, OR-sign, flexible reject strategies, delegation/transfer, print templates, and dynamic data sources (Dict / SQL / HTTP / Spring Bean).
- **Approval Matrix**: Versioned multi-dimensional approver routing (`BpmMatrixRuleEngine`) with full hit audit logs (`BpmMatrixHitLog`).
- **Work Calendar & Timeout Governance**: Tenant holiday/workday calendar (`sy_bpm_work_calendar`) with upcoming reminders and timeout auto-approve, auto-reject, supervisor escalation, or auto-transfer.
- **Trigger Outbox Compensation**: Supports no-code field updates (`set_field`), `@BpmAction` Spring Beans, and HTTP callbacks. Async triggers persist a `PENDING` Outbox row with idempotency keys, retry with backoff, and surface dead letters—no events lost on restart.
- **AI Review, Live Edit & OpenAPI**: Configurable AI model summaries with safe fallback (`AiFallbackStrategy`), live model editing (`bpm-live-edit`), and HMAC-SHA256 signed `/open-api/bpm/**`.

| Visual Process Designer | Process Monitor Center |
| :---: | :---: |
| ![BPM Designer](docs/images/screenshots/bpm-designer.png) | ![BPM Monitor](docs/images/screenshots/bpm-monitor.png) |

---

### 3. Yuxin Enterprise IM & Private Audio/Video

Transport built on `shengyu-spring-boot-starter-websocket` (Netty 4.1 + Protobuf on `:9000 /ws`), business logic in `shengyu-module-system`, client in `shengyu-ui-admin-flutter`:

- **Org Chart as Directory**: Reuses tenant departments and permissions—no second IM account system to sync.
- **Full Messaging Suite**: 1v1/group chat, unread badges, read receipts, recall (120s member / 24h admin), quote reply, single & merge-forward, @mentions, favorites, global search, group files, and `kkFileView 4.4.0` online preview.
- **Server-Owned Call Signaling + Private LiveKit Media**: Call state machines run on your server with conditional DB updates (no multi-device accept race) and transactional Outbox events (no ghost ringing). LiveKit handles only the media plane and deploys cleanly on-prem.
- **Offline & Cross-Platform**: Flutter targeting Android / iOS / Web, Drift (SQLite) local cache, multi-device session kick, optional FCM push, and 4 languages (ZH / EN / JA / KO).

![Yuxin Collaboration and Audio/Video Calls](docs/images/product/yuxin-call-collaboration.png)

| Sessions | Company Switch | Chat | Voice Call | Video Call |
| :---: | :---: | :---: | :---: | :---: |
| ![Sessions](image1.png) | ![Switch](image2.png) | ![Chat](image3.png) | ![Voice](image4.png) | ![Video](image5.png) |

---

### 4. Full-Link Encryption

Three real, toggleable encryption layers built in:

```text
Layer 1 · Dynamic App / IM Transport Encryption (ApiSecurityTransportFilter)
  Client ── RSA-2048-OAEP (SHA-256) handshake ──> Server 256-bit AES session key (Redis, 24h TTL)
  Payload: AES-256-GCM (12B IV + 128-bit Tag + AAD) + Encrypt-then-MAC (HMAC-SHA256)
  Anti-Replay: 60s timestamp window + one-time Redis Nonce; 499 + X-Sec-Rekey auto-rekey

Layer 2 · Annotation-Based Web API Encryption (@ApiEncrypt + ApiEncryptFilter)
  Selective AES / RSA request & response encryption without breaking Swagger debugging

Layer 3 · Transparent Database Column Encryption (MyBatis EncryptTypeHandler)
  Automatic AES encryption on write and decryption on read for sensitive columns
```

---

### 5. Plugin Marketplace Commercial Loop

Turn vertical modules into independently priced SaaS add-ons:

- **Platform Listing & Two-Level Switches**: Half-Year (180d) / Yearly (365d) / Permanent pricing (`platform_plug_app`); separate **Delist** (stops new sales) vs **Global Disable** (instant kill switch).
- **Tenant Ordering & Flexible Grants**: Tenants browse, order, and resubmit rejected orders (`plug_order`); platform reviews or grants direct gifts/trials into `plug_tenant`.
- **Runtime Enforcement & Expiration**: Dynamic menus and `@ss.hasPermission` enforce active entitlements via `PluginAccessChecker` (30s local snapshot cache, immediately invalidated on change); daily jobs (`PlugExpireRemindJob` / `PlugExpireJob`) notify and auto-expire overdue subscriptions.

![Tenant Workspace](docs/images/screenshots/tenant-dashboard.png)

---

## Quick Start

### Prerequisites

JDK 25+ · Maven 3.9+ · MySQL 8.0+ (or PostgreSQL / DM8) · Redis 6.0+ · Node.js 22+ · pnpm 9+ · Flutter stable (optional)

```bash
# 1. Clone and import the single SQL baseline (150 tables, including 30 sy_bpm_* tables)
git clone https://github.com/jinzheyi/yubb-saas-pro.git
cd yubb-saas-pro
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS \`shengyu-saas\` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -u root -p shengyu-saas < sql/mysql/shengyu-saas.sql

# 2. Update MySQL / Redis in shengyu-server/src/main/resources/application-local.yaml, then run:
mvn clean package -DskipTests
java -Xms512m -Xmx2048m -jar shengyu-server/target/shengyu-server.jar --spring.profiles.active=local
```

Start the Vue 3 consoles and optional Yuxin Flutter client:

```bash
# Tenant Console (/admin-api)
cd shengyu-ui/shengyu-ui-admin-vue3 && pnpm install && pnpm front

# Platform Console (/platform-api)
cd shengyu-ui/shengyu-ui-platform-vue3 && pnpm install && pnpm front

# Yuxin Flutter Client (connects to live demo by default; pass IM_ENV=local for local backend)
cd shengyu-ui/shengyu-ui-admin-flutter && flutter pub get && flutter run
```

Or launch everything with Docker Compose:

```bash
mvn clean package -DskipTests
docker compose --env-file docker.env up -d --build
```

---

## Live Demo & Default Accounts

| Entry | URL | Credentials |
| --- | --- | --- |
| Docs & License Verifier | https://shengyukj.top/en/ | Public |
| Tenant Console | https://saas.shengyukj.top/ | `demo@shengyukj.top` / `123456`<br/>`user1@shengyukj.top` / `123456` |
| Yuxin Flutter Web | https://im.shengyukj.top/ | Same as Tenant Console |
| Platform Console | https://saasadmin.shengyukj.top/ | Read-only demo: `demo` / `123456` (`DemoFilter PLATFORM_ONLY` + secret masking; self-hosted super-admin: `admin` / `admin123`) |

Download the latest signed Android APK (`v1.0.3`, 64.0 MB) and verify its SHA-256 on [Quick Experience](https://shengyukj.top/en/guide/explain/experience).

---

## License & Contact

- Licensed under [Apache License 2.0](LICENSE). Apache-2.0 covers the source code only and does not grant trademark rights to "Shengyu" or "Yuxin".
- Official Docs: https://shengyukj.top/en/ · Email: `jin_zheyicn@qq.com` · WeChat: `jinzheyi_yyds`

[![Star History Chart](https://api.star-history.com/svg?repos=jinzheyi/yubb-saas-pro&type=Date)](https://star-history.com/#jinzheyi/yubb-saas-pro&Date)
