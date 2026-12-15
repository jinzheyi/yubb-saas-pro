# 租户端登录体系全链路调研与重构规划总览

> **文档定位**：本文档体系基于对 **Web 租户端（`shengyu-ui-admin-vue3`）**、**Flutter 移动端（`shengyu-ui-admin-flutter`）** 及 **后端认证与多租户底座（`shengyu-module-system`、`shengyu-module-platform`、`shengyu-core`）** 的全链路源码调研形成，旨在为后续登录体系全面重构与 **Flutter App 仿微信扫码登录** 提供唯一事实依据（Single Source of Truth）。

---

## 一、文档目录与职责边界

| 文档 | 核心内容 | 适用对象 |
| :--- | :--- | :--- |
| **[README.md](./README.md)**（本文件） | 调研总览、整体架构图、核心结论摘要与分阶段重构路线图 | 全体研发 / 架构 / 产品 |
| **[current-architecture-and-flows.md](./current-architecture-and-flows.md)** | 现状全链路剖析：双层用户模型（`SaasUserDO` / `AdminUserDO`）、Web 登录/社交/SSO、Flutter 登录/Token 刷新/IM WS 鉴权、后端过滤器与 API/数据表清单 | 全栈研发 |
| **[gaps-bugs-and-audit.md](./gaps-bugs-and-audit.md)** | 审计清单：半成品占位、已确认 Bug（含精确文件与行号）、安全/配置隐患、架构与体验优化项 | 架构 / 测试 / 安全审计 |
| **[refactor-and-qr-login-design.md](./refactor-and-qr-login-design.md)** | 重构与新需求设计：多端认证契约统一、**Flutter App 仿微信扫码登录 Web 端完整方案**（状态机、安全防线、接口契约、端侧改造）、第三方登录与安全加固 | 后端 / Flutter / 前端 |

---

## 二、现状整体架构总览

圣钰 SaaS 租户端采用 **「全局 SaaS 账号（`SaasUserDO`） + 租户成员账号（`AdminUserDO`）」** 的两级身份模型，并与平台运营端（`PlatformUserDO`）在 OAuth2 Token 存储、安全过滤器链上完全隔离：

```mermaid
flowchart TB
    subgraph Clients["客户端层"]
        Web["Web 租户端 (shengyu-ui-admin-vue3)<br/>/admin-api/** | clientId: tenant"]
        App["Flutter App (shengyu-ui-admin-flutter)<br/>/admin-api/** + WS | clientId: tenant"]
        Third["第三方 OAuth (钉钉 / 企微 / 微信)"]
    end

    subgraph CoreFilters["shengyu-core 安全与多租户网关层"]
        TF["TenantContextWebFilter<br/>解析 Header: tenant-id"]
        SF["TokenAuthenticationFilter<br/>校验 Bearer Token -> LoginUser"]
        TSF["TenantSecurityWebFilter<br/>校验 tenant-id 与 LoginUser.tenantId 一致性"]
    end

    subgraph SystemBiz["shengyu-module-system (租户认证与业务)"]
        AC["AuthController (/admin-api/system/auth/*)<br/>Web & Flutter 当前共用"]
        AAC["AppAuthController (/app-api/system/auth/*)<br/>预留移动端接口（未接通社交/设备落库）"]
        AAS["AdminAuthServiceImpl<br/>校验 SaasUser -> 选定默认/可用租户 -> 签发 Token"]
        O2["OAuth2TokenServiceImpl<br/>Redis + MySQL (system_oauth2_access_token)"]
        WS["WebSocketAuthServiceImpl<br/>IM 长连接鉴权 SPI"]
    end

    subgraph PlatformBiz["shengyu-module-platform (平台共享能力)"]
        SC["SocialClientServiceImpl / SocialUserServiceImpl<br/>JustAuth 封装 (tenant_social_client / user / bind)"]
        PT["TenantService / PlatformOAuth2ClientService"]
    end

    Web --> TF
    App --> TF
    Third -. "回调 /social-login" .-> Web
    TF --> SF --> TSF --> AC
    TSF --> AAC
    AC --> AAS
    AAC --> AAS
    AAS --> O2
    AAS --> SC
    AAS --> PT
    App -- "WS AUTH_REQ" --> WS --> O2
```

---

## 三、核心调研结论摘要

### 1. 架构亮点（可复用底座）
- **两级用户解耦清晰**：`SaasUserDO` 负责全局凭证（邮箱/密码/手机号/默认租户），`AdminUserDO` 负责租户内成员状态与权限，`AdminAuthServiceImpl` 登录后自动匹配可用租户并签发租户级 Token，支持无感切租户（`toTenant`）。
- **Flutter Token 生命周期健壮**：具备单飞刷新锁（`RefreshTokenCoordinator`）、HTTP 401 与业务码 `code == 401` 双重拦截重试、`FlutterSecureStorage` 加密存储、IM WebSocket 鉴权与 `KickedDialog` 踢下线联动。
- **二维码底层能力已就绪**：后端已有 `QRCodeUtil`，Flutter 端已集成 `mobile_scanner: ^7.2.0` 与 `CameraCapturePage`（当前仅用于群聊二维码/URL 跳转）。

### 2. 突出问题（半成品、Bug 与安全隐患）
1. **大量前端/移动端登录入口为半成品**：
   - Web 端 `QrCodeForm.vue`、`RegisterForm.vue`、`ForgetPasswordForm`（缺失组件）、GitHub/Alipay（`type: 0`）均为占位实现。
   - Flutter 端「手机号登录」仅静态文本无交互，无验证码、无第三方登录、无登录前选租户、退出登录未调用后端 `/logout`。
2. **已确认的阻塞级 Bug**：
   - **后端 `UserProfileController.getUserProfile()` 传错 ID**（传入 `AdminUserDO.id` 而非 `SaasUserDO.id`），且 `shengyu-module-system` **缺失租户侧 `SocialUserController`**，导致 Web 个人中心社交账号绑定/解绑链路断裂。
   - **后端 `SocialClientServiceImpl.buildAuthRequest()` 线程安全隐患**：通过反射直接修改可能被复用的 `AuthRequest.config`，且 `SocialClientDO` 仅按 `(userType, socialType)` 唯一，未实现租户级隔离。
   - **Web 端多处运行时风险**：`LoginForm.vue` / `SocialLogin.vue` `finally` 中 `loading.value.close()` 空指针隐患、`LoginForm.vue` 与 `MobileForm.vue` 未正确解析/传递 `tenant-id`、`SocialLogin.vue` 共享全局 `useLoginState` 导致回调页可能白屏。
3. **配置与多租户边界漏洞**：
   - `/system/auth/refresh-token` 和 `/system/auth/logout` 未加入 `shengyu.tenant.ignore-urls`，导致缺失 `tenant-id` 请求头时被 `TenantSecurityWebFilter` 拦截报错（400）。
   - **OAuth2.0 联合登录（SSO Server）多租户链路断裂**：`/admin-api/system/oauth2/token` 与 `/check-token` 同样漏出 `tenant.ignore-urls`；即使放行，`grantAuthorizationCodeForAccessToken` 也未从 `OAuth2CodeDO` 恢复 `TenantContextHolder`，导致签发出的 Token `tenant_id = null`；且存在 `state` 缺省校验必败、`redirect_uri` 前缀匹配开放重定向、租户端 `OAuth2ClientController` 缺失（前端 404）、前端 `/sso` 重定向丢失 query 参数等问题。
   - `application.yaml` 中写死了 `sms-code.begin-code: 9999`、`api-encrypt` 密钥及 `application-local/dev.yaml` 中的微信/钉钉密钥。
   - `AppAuthLoginReqVO` 定义了设备信息但未落库，`AdminAuthServiceImpl.logout` 仍为全量按 `userId` 踢下线（有 `TODO`）。

---

## 四、全面重构分阶段路线图

| 阶段 | 目标 | 核心改造项 |
| :--- | :--- | :--- |
| **Phase 1：P0 止血与链路对齐** | 修复现有阻断 Bug 与安全边界 | 1. 将 `/refresh-token`、`/logout`、`/oauth2/token`、`/oauth2/check-token` 纳入 `tenant.ignore-urls`，并修复 `OAuth2GrantServiceImpl` 恢复 `TenantContextHolder`、`state` 判等及 `redirect_uri` 校验；<br/>2. 修复 `UserProfileController` `saasUserId` 传参，补齐租户侧 `SocialUserController`；<br/>3. 修复 `SocialClientServiceImpl` 反射并发竞争；<br/>4. 修复 Web `LoginForm`/`SocialLogin`/`MobileForm`/`SSOLogin` 的 `loading` 空指针、租户解析与 `/sso` 参数丢失问题；<br/>5. 清理 YAML 硬编码万能短信验证码 `9999` 与明文密钥；<br/>6. Flutter 退出登录补齐后端 `/logout` 调用。 |
| **Phase 2：P1 扫码登录与多端闭环** | 落地 Flutter App 仿微信扫码登录、补全半成品 | 1. **实现 Flutter App 扫码登录 Web 端**（Redis 状态机 + Web 轮询/WS + App `CameraCapturePage` 扩展 + 确认页风控）；<br/>2. **统一 App 与 Web 认证契约**（对齐 `AppAuthController` 与 `AuthController`，实现基于 `deviceId`/`deviceType` 的精准设备踢下线与多端在线管理）；<br/>3. 明确租户端 `OAuth2Client` 管理策略（补齐后端控制器或收敛至平台端），补全 Web 端找回密码、注册闭环，以及 Flutter 端手机号验证码登录；<br/>4. 清理/隐藏未实现的占位入口（如 `type: 0` 的 GitHub/Alipay）。 |
| **Phase 3：P2 第三方登录深化与企业安全** | 完善生态接入与高阶安全治理 | 1. 补齐微信开放平台（`WECHAT_OPEN`）PC 扫码与移动端原生微信/Apple 登录；<br/>2. 评估并落地租户级独立社交应用配置（`tenant_id` 隔离）；<br/>3. 前端 RememberMe 密码存储与登录传输加密治理、登录风控（失败锁定/异地提醒/MFA 扩展）。 |
