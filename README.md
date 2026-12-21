<p align="center">
 <img src="https://img.shields.io/badge/Spring%20Boot-2.7.18-blue.svg" alt="Spring Boot">
 <img src="https://img.shields.io/badge/Vue-3.5-brightgreen.svg" alt="Vue">
 <img src="https://img.shields.io/badge/Flutter-3.x-02569B.svg" alt="Flutter">
 <img src="https://img.shields.io/badge/MySQL-8.0-blue.svg" alt="MySQL">
 <img src="https://img.shields.io/badge/LiveKit-私有化音视频-orange.svg" alt="LiveKit">
 <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-blue.svg" alt="Apache-2.0 License"></a>
</p>

<h1 align="center">圣钰 SaaS Pro</h1>

<p align="center">
  <b>多租户 SaaS 运营平台 + 自研工作流引擎 + 企业级 IM 与音视频，四端一体的企业数字化底座</b>
</p>

<p align="center">
  平台运营端 · 租户管理端 · 钰信 Flutter App · 统一服务端<br/>
  一套代码，交付完整的企业级产品，而不是一堆需要拼装的后台模板
</p>

<p align="center">
  如果这个项目对你有启发或帮助，欢迎 <b>Star ⭐ Fork 👀</b>，这是对独立开发者最大的鼓励
</p>

---

## 🖼 一分钟看懂这个项目

| 租户工作台 | 自研可视化流程设计器 |
| --- | --- |
| ![租户工作台](docs/images/screenshots/tenant-dashboard.png) | ![流程设计器](docs/images/screenshots/bpm-designer.png) |

| 流程监控中心 | 平台运营指挥台 |
| --- | --- |
| ![流程监控](docs/images/screenshots/bpm-monitor.png) | ![平台指挥台](docs/images/screenshots/platform-dashboard.png) |

> 以上均为系统真实运行界面截图，非概念图。

## ✨ 它解决了什么问题

**你是要做一个 SaaS 产品、企业内部平台，还是给客户做私有化交付？无论哪条路，你都绕不开这些底座：**

| 你要做的 | 这个项目已经做好的 |
| --- | --- |
| 多租户 SaaS 运营 | 租户/套餐/账号体系、租户级菜单与数据隔离、OAuth2 终端租户级覆盖 |
| 审批流与业务流程 | **自研可视化流程引擎**：拖拽设计、审批矩阵、超时自动审批/升级/转办、触发器补偿、AI 审单 |
| 企业内部沟通协作 | 钰信 Flutter App：组织通讯录、单聊群聊、已读回执、群文件、音视频通话 |
| 私有化音视频 | LiveKit 媒体面独立部署，信令/呼叫状态/审计由服务端统一管理，客户网络内落地 |
| 安全与合规 | RSA 密钥协商 + AES-256-GCM 全链路加密 + 防重放 + 证书固定，四端同一租户边界 |
| 持续扩展 | 插件市场订阅体系、表单/大屏设计器、代码生成器、开放接口（OpenAPI） |

**一句话：把「从零到可交付」之间最贵的 6~12 个月底座开发，直接省掉。**

---

## 🎯 核心亮点

### 🔄 自研工作流引擎（项目的灵魂）

这不是简单集成开源工作流，而是基于 `shengyu-core` 独立沉淀的流程引擎内核（`shengyu-spring-boot-starter-bpm`）+ 业务层完整实现：

- **可视化流程设计器**：基础信息 → 表单设计 → 流程画布 → 扩展设置，四步发布；审批节点、条件分支、延迟等待、触发器节点拖拽即用
- **审批矩阵**：按规则码 × 组织维度自动命中审批人，命中日志全程可追溯
- **超时治理**：临近提醒（站内信）、超时自动通过/拒绝/升级上级主管/自动转办，全部留痕审计
- **可靠性内核**：触发器失败自动退避重试 + Outbox 补偿恢复 + 分布式锁多实例安全，进程重启不丢事件
- **AI 审单**：接入自建 AI 模型配置，审批意见智能摘要
- **流程监控中心**：在途实例、超时/超期、触发器异常与死信、节点耗时分析，一屏总览

### 🏢 真·多租户 SaaS 架构

- 平台端运营租户、套餐、平台用户与全局能力；租户端独立完成组织、权限与业务配置
- 租户上下文贯穿全部请求链路：RBAC + 数据权限 + 租户级菜单/字典/OAuth2 客户端配置
- 租户可以拥有自己的管理员、套餐边界、插件订阅与审计日志

### 💬 钰信：长在组织架构上的企业 IM

- Netty + Protobuf 高性能实时通道，会话/消息/群组/设备/推送/审计统一服务端治理
- 微信级体验：引用回复、合并转发、@ 提及、已读回执、消息收藏、群文件、消息搜索
- 组织即通讯录：租户端维护的部门/成员/权限直接成为协作边界，不用再维护第二套 IM 账号体系
- 单聊/群聊语音视频，来电通知 + 原生来电界面 + 悬浮小窗/桌面画中画（PiP）

### 🔐 全链路传输安全（企业级、零成本接入）

- App 端 `RSA-2048-OAEP` 协商 256-bit AES 会话密钥，服务端托管 Redis，客户端零硬编码密钥
- 请求/响应全量 `AES-256-GCM` 加密 + `HMAC-SHA256` 签名 + Timestamp/Nonce 防重放
- Flutter Release 禁代理直连、仅信任系统 CA、支持证书指纹固定（TLS Pinning）、R8 + 符号混淆

### 🔌 插件市场与订阅运营

- 平台端上架插件应用、维护价格与版本；租户端浏览、订阅、续费
- 订阅到期自动提醒（站内信模板 + 定时任务）、授权到期自动停用，形成完整商业闭环

---

## 🧭 系统架构

```text
平台管理端 Vue 3 ─┐
租户管理端 Vue 3 ─┼─ HTTPS / OAuth2 ─> shengyu-server（统一入口与应用启动）
钰信 Flutter App ─┤                         ├─ system：租户、组织、权限、流程、IM 业务
                  │                         ├─ platform：平台运营、租户套餐与全局配置
                  │                         ├─ infra：文件、代码生成、任务、配置、监控日志
                  │                         └─ framework：安全、数据权限、缓存、WebSocket 等通用能力
                  └─ Netty WebSocket / Protobuf ─> 实时 IM 通道

MySQL 8（业务数据）  Redis（缓存/会话）  LiveKit（语音视频媒体与 TURN）
```

```mermaid
flowchart LR
    P[平台管理端<br/>运营租户、套餐与全局能力] --> S[统一服务端]
    T[租户管理端<br/>维护组织、权限、流程与业务] --> S
    A[钰信 App<br/>员工沟通、协作与通话] --> S
    S --> G[租户上下文 + RBAC + 数据权限]
    S --> I[Netty + Protobuf<br/>实时 IM]
    S --> M[LiveKit<br/>语音视频媒体]
    S --> D[(MySQL + Redis)]
    T -.组织、成员、权限同步.-> A
    I -.消息与状态实时同步.-> A
    M -.低延迟音视频.-> A
```

管理侧建立可信的组织与权限，钰信直接消费这些业务边界，服务端把消息、通话、审计和数据治理统一在同一个租户域内——这是本项目与「后台系统外挂聊天工具」的本质区别。

### 技术栈

**后端**：Spring Boot 2.7.18 · MyBatis-Plus · Spring Security + OAuth2 · Redis · MySQL 8.0 · Netty + Protobuf · Quartz · 自研 BPM 内核（shengyu-core 独立中央仓库依赖）

**前端**：Vue 3.5 + TypeScript · Vite 5.1 · Element Plus · Pinia · ECharts

**钰信 App（Flutter）**：Flutter（Android/iOS/Web）· Riverpod · GoRouter · Drift/SQLite 本地缓存 · LiveKit · Firebase 推送 · ARB 四语言国际化（中/英/日/韩）

---

## 📸 更多真实界面

| 审批中心（流程办理） | 平台端租户管理 |
| --- | --- |
| ![审批中心](docs/images/screenshots/bpm-center.png) | ![租户管理](docs/images/screenshots/platform-tenant.png) |

| 平台端地区管理（行政区划级联维护） | 钰信移动协作与音视频 |
| --- | --- |
| ![地区管理](docs/images/screenshots/platform-area.png) | ![钰信通话](docs/images/product/yuxin-call-collaboration.png) |

### 钰信 App 真机截图

![会话列表](image1.png)
![企业切换](image2.png)
![对话页](image3.png)
![语音通话](image4.png)
![视频通话](image5.png)

> 平台端应用版本运营界面（Android/iOS/鸿蒙多渠道版本、强制更新策略、安装包校验）见 [docs/images/product/platform-app-release.jpg](docs/images/product/platform-app-release.jpg)。

---

## 🚀 快速开始

### 环境要求

- JDK 8+ · Maven 3.6+ · MySQL 8.0+ · Redis 6.0+ · Node.js 16+ · pnpm 8.6+

### 传统部署（本地 / 独立服务器）

1. **克隆项目**
```bash
git clone https://gitee.com/jinzheyi/yubb-saas-pro.git
cd yubb-saas-pro
```

2. **初始化数据库**
```bash
# 导入纯净初始化脚本（完整表结构 + 平台/租户/菜单/字典/定时任务等必备基础数据）
mysql -u root -p < sql/mysql/shengyu-saas.sql
```

3. **编译并启动后端服务**
```bash
# 1) 如本地联调自研底层框架 shengyu-core（19 模块），请先在 shengyu-core 目录执行：
#    mvn clean install -Dmaven.test.skip=true
# 2) 修改 shengyu-server/src/main/resources/application-local.yaml 中的 MySQL / Redis 连接信息
# 3) 编译打包并启动
mvn clean package -Dmaven.test.skip=true
java -Xms512m -Xmx2048m -jar shengyu-server/target/shengyu-server.jar --spring.profiles.active=local
```

4. **启动 Web 管理后台（Vue3）**

租户端：
```bash
cd shengyu-ui/shengyu-ui-admin-vue3
pnpm install && pnpm front
```

平台端：
```bash
cd shengyu-ui/shengyu-ui-platform-vue3
pnpm install && pnpm front
```

> 传统 Nginx 生产部署：分别执行 `pnpm build:prod`，将生成的 `dist-admin` / `dist-platform` 静态资源交由 Nginx 托管并反向代理 `/admin-api`、`/platform-api` 至后端 `48080`、`/ws` 至 `9000`。

5. **启动钰信 Flutter App**
```bash
cd shengyu-ui/shengyu-ui-admin-flutter
flutter pub get && flutter run

# 构建瘦身混淆版 Android Release 分架构安装包（arm64 约 26.8MB）
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols
```

钰信除 HTTP API 外还需访问 IM WebSocket（默认服务端端口 `9000`）。语音视频通话联调请先按 [`deploy/livekit/README.md`](deploy/livekit/README.md) 部署 LiveKit；真机必须能路由访问 LiveKit 节点公布的地址。

### Docker 一键部署

```bash
# 1. 先打后端可执行 Jar 包（供 shengyu-server/Dockerfile 使用）
mvn clean package -Dmaven.test.skip=true

# 2. 按需修改 docker.env（数据库密码、LiveKit 密钥、前端 API 地址等）后一键启动全套容器
docker compose --env-file docker.env up -d --build

# 3. （可选）启动配套 LiveKit 实时音视频集群
cd deploy/livekit && docker compose up -d
```

访问地址：
- 租户端管理后台：http://localhost:8080
- 平台端管理后台：http://localhost:8081
- 钰信 Flutter Web：http://localhost:8082
- 后端 HTTP 接口：http://localhost:48080
- IM Netty WebSocket：`ws://localhost:9000`（容器端口可通过 `IM_WEBSOCKET_HOST_PORT` 调整）
- kkFileView 文件预览：http://localhost:48090

部署细节（宿主机复用 MySQL/Redis、LiveKit 私有化与网络自检）见 [`deploy/`](deploy/) 与 [`Docker-HOWTO.md`](Docker-HOWTO.md)。

---

## 🌐 在线体验

### 官网地址
[http://shengyukj.top/](http://shengyukj.top/)

### 在线演示环境

**平台端**
- 地址：[http://saasadmin.shengyukj.top](http://saasadmin.shengyukj.top)
- 账号：test / 123456

**租户端**
- 地址：[http://saas.shengyukj.top](http://saas.shengyukj.top)
- 账号：jin_zheyicn@qq.com / shengyukj578503

### 钰信 Android 安装体验

- 正式签名安装包：[下载钰信 Android v1.0.2（构建号 3）](https://shengyukj.top/download/yuxin-android-v1.0.2-build3.apk)
- 首次安装：使用 Android 手机浏览器下载后，按系统提示允许该浏览器安装应用，再完成安装。已安装旧版的用户可直接覆盖安装。
- 后续更新：在钰信中进入「设置 → 关于钰信 → 检查更新」，应用内自动获取版本提示并校验下载。
- iOS / 鸿蒙：暂未接入正式分发渠道（TestFlight / App Store / MDM、华为签名链路），接入后按正式渠道发布。

安装包大小与 SHA-256 校验值以官网[快速体验](https://shengyukj.top/guide/explain/experience.html)页面为准。

### 开源自部署初始账号（必读）

导入 [`sql/mysql/shengyu-saas.sql`](sql/mysql/shengyu-saas.sql) 后，系统内置以下脱敏演示账号与基础配置：

**初始登录账号**
- **平台端管理后台**（默认端口 `8081` / Docker `8081`）：账号 `admin`，密码 `admin123`
- **租户端管理后台 & 钰信 Flutter App**（演示企业：`圣钰科技演示企业`）：
  - 管理员账号：`demo@shengyukj.top` / `123456`
  - 成员测试账号：`user1@shengyukj.top` / `123456`（可用于双端互加好友、单聊与音视频通话测试）
  - 通用新建用户默认初始密码（`sys.user.init-password`）：`123456`（上线前请务必全部修改）

**头像与文件存储域名配置**
- 初始化脚本已将内置账号历史头像置空（自动展示默认占位头像），登录后可在「个人中心」重新上传。
- 脚本内置本地文件存储配置（`basePath` 为 `/tmp/shengyu-upload`，`domain` 为 `http://127.0.0.1:48080`）。部署到非本机/公网或真机联调时，请在「基础设施 → 文件配置」中将 `domain` 修改为实际后端访问地址，或切换阿里云/腾讯云/MinIO 等对象存储。

**邮箱、短信与地图参数配置**
- 脚本已预置邮件/短信模板，但**不含个人邮箱授权码与云厂商短信私钥**。使用邮箱注册/密码重置前，请在「消息中心 → 邮箱账号」添加自己的 SMTP 发信账号。
- 生产环境使用定位与音视频通话，请替换参数 `tencent.lbs.key`（腾讯地图 Key）及 `docker.env` / `application-*.yaml` 中的 `im.call.livekit.*` 密钥。

---

## 📋 功能模块全景

### 平台端（运营视角）

- **租户运营**：租户创建/配置/套餐管理、租户菜单、终端配置（OAuth2 客户端租户级覆盖：密钥/令牌有效期/回调地址/状态）
- **应用运营**：插件应用上架与定价、插件订单、应用版本发布（多渠道/最低可用构建/强制更新）
- **基础数据**：地区管理（行政区划级联维护）、字典、参数、菜单、公告
- **认证与安全**：OAuth2 应用与令牌、验证码、三方登录、敏感词管理
- **审计闭环**：登录日志、操作日志、API 访问日志、错误日志
- **消息中心**：短信、邮件、站内信（模板化）

### 租户端（业务视角）

- **组织架构**：部门、岗位、成员、外部联系人
- **权限治理**：角色、菜单、数据权限、租户套餐边界
- **工作流中心**：表单管理、流程模型、流程办理（发起/待办/已办/抄送/草稿）、流程监控、转办配置、套打模板、OpenAPI 应用、工作日历
- **插件应用**：应用市场、我的插件、插件订单（订阅/续费/到期治理）
- **IM 审计**：消息审计、敏感词、通知消息

### 钰信 App（员工视角）

| 能力域 | 已覆盖能力 |
| --- | --- |
| 账号与工作空间 | 统一登录、会话保持、多租户工作空间切换、个人资料与设备管理、工作台 |
| 组织与联系人 | 企业通讯录、星标/关注、群创建与成员治理、邀请码/入群审批 |
| 会话与消息 | 单聊群聊、未读角标、置顶免打扰、已读回执、引用回复、逐条/合并转发、@ 提及、收藏、历史与全局搜索 |
| 富媒体协作 | 图片/视频/语音/文件/位置/名片/表情/合并聊天记录、群文件与预览 |
| 通话 | 单聊/群聊语音视频、来电通知与原生来电界面、呼叫状态服务端统一记录 |
| 可靠性 | 本地 SQLite 缓存（复合消息无损还原）、凭据安全存储、静默重连、推送设备登记 |
| 国际化 | ARB 资源：中文/英文/日文/韩文 |

---

## 📁 项目结构

```
yubb-saas-pro/
├── shengyu-dependencies/          # 依赖版本管理（引入远程 shengyu-core-bom）
├── shengyu-module-system/         # 租户端业务模块（组织/权限/流程/IM/插件）
├── shengyu-module-platform/       # 平台端业务模块（租户/套餐/运营/审计）
├── shengyu-module-infra/          # 基础设施模块（文件/代码生成/任务/日志）
├── shengyu-server/                # 服务启动模块
├── shengyu-ui/
│   ├── shengyu-ui-admin-vue3/    # 租户端前端
│   ├── shengyu-ui-platform-vue3/ # 平台端前端
│   └── shengyu-ui-admin-flutter/ # 钰信企业级通讯 App（Flutter）
├── deploy/                        # Docker、LiveKit 与本地部署配置
├── docker.env                     # Docker 一键部署环境变量模板
├── docker-compose.yml             # 基础服务与 Web 管理端一键编排
└── sql/mysql/shengyu-saas.sql     # 纯净数据库初始化脚本（唯一基线）
```

---

## 📊 版本说明

### 📓 登记开源版

适合希望研究项目架构、开展学习与自主二次开发的开发者。

获取方式：
- 在 Gitee/GitHub 为项目点赞 Star
- 在登记平台进行使用登记（仅用于宣传，不会骚扰用户）

### 💎 商用 Pro 版

> **面向企业交付、项目采购与长期二开。** 以「多租户企业管理 + 钰信协同通讯 + 私有化实时音视频 + 可持续交付支持」为核心，帮助团队在统一的组织、权限、业务和协作体系上快速落地产品。

| 权益项 | 登记开源版 | 商用 Pro 版 | 说明 |
| --- | :---: | :---: | --- |
| 平台端与租户端基础业务 | ✅ | ✅ | 平台运营与租户管理基础能力 |
| 钰信企业通讯 App 与实时协作 | 以开源仓库当前发布内容为准 | ✅ | Pro 版面向完整交付、持续集成与实施支持 |
| 私有化 IM / 音视频部署方案 | 参考仓库文档 | ✅ | 结合客户网络、域名、证书落地 |
| 商用授权 | ✅ | ✅ | 具体范围以双方约定为准 |
| 二开后申请软著 | ✅ | ✅ | 材料与流程按实际项目确认 |
| 插件市场与租户切换 | ✅ | ✅ | 支持插件体系及钉钉/企业微信模式动态切换 |
| 二次授权给客户 | ❌ | ✅ | 登记版仅限自用 |
| 官网新插件集成 | ❌ | ✅ | 按 Pro 版服务约定执行 |
| 合理需求定制支持 | ❌ | ✅ | 结合项目范围评估 |
| 二次开发问题协助 | ❌ | ✅ | 购买后半年内 |
| 版本升级协助 | ❌ | ✅ | 购买后半年内 |
| 专属技术交流群 | ❌ | ✅ | 交付期间协作沟通 |

**推荐采购场景**
- 交付一套包含 SaaS 运营后台、租户业务后台和员工移动协作 App 的企业数字化产品
- 将已有业务系统接入私有化 IM、企业通讯录、群协作和音视频通话，并保留自主部署与二开能力
- 减少从零建设多租户、权限、审计、流程和实时通信底座的周期，把研发资源投入行业业务本身

采购前建议明确目标部署方式（公有云/私有化）、预计租户数量、是否需要钰信 App、音视频网络条件及行业定制范围。联系入口见文末。

---

## 🔧 开发指南

### 后端规范

- 按功能模块组织：`controller`（请求响应）/ `service`（业务逻辑）/ `dal`（实体）/ `mapper`（数据库操作）
- 控制器方法标注 `@Operation`（Swagger），返回值统一 `CommonResult`，分页统一 `PageParam`
- 所有租户业务表必须包含标准字段：

```sql
`id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
`creator` varchar(64) NULL DEFAULT '' COMMENT '创建者',
`create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
`updater` varchar(64) NULL DEFAULT '' COMMENT '更新者',
`update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
`deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
`tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
```

### 前端规范

- Vue 3 + TypeScript + Vite，组件 PascalCase，统一 `<script setup>` + Composition API
- 目录：`api/` `components/` `views/` `store/` `router/` `styles/` `utils/`

### 服务端模块职责

| 模块 | 主要职责 |
| --- | --- |
| `shengyu-module-system` | 租户侧账号、组织、角色权限、流程、通知、插件、敏感词，以及 IM 会话/消息/群组/设备/搜索/收藏/回执/通话 |
| `shengyu-module-platform` | 平台账号、租户/套餐、平台权限、字典、公告、短信邮件、OAuth2、插件运营与平台级日志 |
| `shengyu-module-infra` | 文件与文件配置、代码生成、数据源、定时任务、Redis 运维、API 访问与错误日志 |
| `shengyu-core`（外部依赖） | 独立中央仓库组件库：Web、安全认证、MyBatis、Redis、数据权限、租户、WebSocket 与自研工作流内核 |

### 钰信音视频通话链路

- **业务控制面**：App 通过服务端创建/接听/拒接/取消/结束呼叫；服务端负责成员范围、呼叫状态、记录与 LiveKit Webhook 业务回写
- **实时媒体面**：LiveKit 负责语音视频与 TURN/ICE 协商，独立 Compose 私有化部署
- **交付前检查**：`deploy/livekit/verify-network.sh` 辅助检查节点发布与容器网络

---

## 📝 开发文档

- 官网文档中心：[http://shengyukj.top/](http://shengyukj.top/)
- [LiveKit 私有化部署与网络校验](deploy/livekit/README.md)
- [Docker 部署指南](Docker-HOWTO.md)
- [纯净数据库初始化脚本](sql/mysql/shengyu-saas.sql)

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 提交 Pull Request

## 📄 开源协议

本项目采用 [Apache License 2.0](LICENSE) 开源协议。除 `LICENSE`、文件头或第三方依赖声明另有说明外，使用、修改和再分发本项目时应保留 Apache-2.0 许可证、版权声明与必要的变更说明。Apache-2.0 授予源码使用权，不授予「圣钰」「钰信」等名称、标识、商标或品牌素材的商业使用许可；第三方组件、图标、字体、音视频与云服务仍分别受其自身条款约束。

## ⚖️ 使用与合规提示

圣钰 SaaS Pro 面向组织内部的即时消息、协同办公、文件交换及互联网实时协作。产品不提供运营商网络接入、号码资源经营或公共电话服务能力；语音/视频功能仅用于经授权用户之间的互联网协作。

部署者、集成方及实际运营者应对自身的产品、用户、数据、内容、网络安全和对外服务独立负责，并依法落实适用的主体资质、备案、隐私保护、账号治理、服务规则和风险处置要求。不得将本项目用于任何违反适用法律、损害他人合法权益或破坏网络安全的用途。

完整的适用范围、运营者义务、投诉举报与责任边界，请阅读官网的[《合规使用与责任边界说明》](https://shengyukj.top/guide/explain/compliance-notice)。

## 💬 联系我们

- 官网：[http://shengyukj.top/](http://shengyukj.top/)
- Gitee：[https://gitee.com/jinzheyi/yubb-saas-pro](https://gitee.com/jinzheyi/yubb-saas-pro)
- GitHub：[https://github.com/jinzheyi/yubb-saas-pro](https://github.com/jinzheyi/yubb-saas-pro)

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=jinzheyi/yubb-saas-pro&type=Date)](https://star-history.com/#jinzheyi/yubb-saas-pro&Date)

如果这个项目对你有帮助，请给我们一个 Star ⭐ —— 这对独立开发者真的非常重要。

---

**作者**：圣钰科技（独立开发者）  
**更新时间**：2026年12月
