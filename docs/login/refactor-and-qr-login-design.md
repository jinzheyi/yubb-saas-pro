# 登录体系全面重构与 Flutter App 扫码登录设计方案

> 本文档基于现状调研与审计清单，给出 **租户端登录体系全面重构方案**，并重点设计 **Flutter App 仿微信扫码登录 Web 端** 的完整技术方案、安全防线与接口契约。

---

## 一、整体重构目标与原则

1. **多端契约统一**：明确 `/admin-api/system/auth/*`（Web 端）与 `/app-api/system/auth/*`（Flutter App 端）的职责边界，或统一通过 `clientId` + `deviceType`/`deviceId` 区分终端，消除接口命名分叉（`toTenant` vs `to-tenant`）与能力不对等。
2. **多租户边界清晰**：登录前/刷新/退出等不依赖特定租户的接口统一纳入 `tenant.ignore-urls`；登录后所有业务请求强校验 `tenant-id` 与 `LoginUser.tenantId` 一致性。
3. **设备级会话治理**：将 `deviceType`、`deviceId`、`deviceName` 真正写入 `OAuth2AccessTokenDO` / `OAuth2RefreshTokenDO`（或扩展字段），支撑「按设备精确踢下线」「单端互踢/多端共存策略」与「扫码登录设备展示」。
4. **补齐闭环、清理占位**：落地 Flutter App 扫码登录，修复社交绑定/解绑断裂，补全 Web 找回密码/注册与 Flutter 手机号登录，移除无意义的占位入口。

---

## 二、核心新特性设计：Flutter App 扫码登录 Web 端（仿微信）

### 2.1 现有基础设施评估
- **后端**：已有 `QRCodeUtil`、`StringRedisTemplate`、`AdminAuthServiceImpl`（已解耦 `SaasUserDO` 认证与 `AdminUserDO` Token 签发）、IM WebSocket 推送能力。
- **Flutter 端**：`pubspec.yaml` 已集成 `mobile_scanner: ^7.2.0`，且 `CameraCapturePage`（`CameraCaptureMode.qrScan`）已支持扫码入口，当前仅处理 `http(s)://` 跳转和群聊加群。
- **Web 端**：已有 `QrCodeForm.vue` 占位组件与 `Qrcode` 渲染组件。

### 2.2 二维码状态机与 Redis 存储设计

```mermaid
stateDiagram-v2
    [*] --> PENDING: Web 调用 /qr/generate
    PENDING --> SCANNED: App 扫码调用 /qr/scan (需 App 已登录)
    PENDING --> EXPIRED: Redis TTL 到期 (180s)
    SCANNED --> CONFIRMED: App 点击「确认登录」(/qr/confirm)
    SCANNED --> CANCELLED: App 点击「取消」(/qr/cancel)
    SCANNED --> EXPIRED: 超时未确认 (TTL 到期)
    CONFIRMED --> [*]: Web 凭一次性 qrTicket 换取 Token 后销毁
    CANCELLED --> [*]: Web 提示已取消并引导刷新
    EXPIRED --> [*]: Web 提示二维码已过期，点击刷新
```

- **Redis Key**：`auth:qr:session:{qrId}`，TTL **180 秒**（3 分钟）。
- **Value（JSON）**：
  - `qrId`：UUID / 随机高熵串（32 位以上）。
  - `qrSecret`：仅返回给生成该二维码的 **Web 端**，用于轮询/换取 Token 校验，防止他人仅凭 `qrId` 劫持登录态。
  - `status`：`PENDING` | `SCANNED` | `CONFIRMED` | `CANCELLED` | `EXPIRED`。
  - `webIp` / `webUserAgent` / `webLocation`：生成二维码时记录 Web 端设备与 IP 归属地，供 App 确认页风控展示。
  - `saasUserId` / `nickname` / `avatar`：App 扫码后写入，供 Web 端脱敏展示「已扫码，请在手机上确认」及头像。
  - `targetTenantId`：App 确认登录时可指定当前租户或目标租户 ID（可选，不传则沿用 `SaasUserDO.defaultTenant`）。
  - `oneTimeTicket`：App 确认后生成的一次性兑换码（TTL 30 秒），Web 端凭 `qrId + qrSecret + oneTimeTicket` 换取正式 `AuthLoginRespVO` 并立即删除 Redis Key。

### 2.3 全链路时序图

```mermaid
sequenceDiagram
    actor WUser as Web 端用户
    participant Web as Web QrCodeForm.vue
    participant BE as 后端 AuthQrController + Redis
    participant App as Flutter App (已登录)

    WUser->>Web: 切换到「扫码登录」
    Web->>BE: POST /system/auth/qr/generate (PermitAll + TenantIgnore)
    BE->>BE: 生成 qrId + qrSecret，存 Redis (status=PENDING, TTL=180s)
    BE-->>Web: 返回 qrId, qrSecret, qrContent("sylogin://qr?id=xxx"), expireSeconds
    Web->>Web: 渲染二维码，开启轮询 GET /system/auth/qr/poll (每 2s) 或 WS 订阅

    Note over App: 用户打开 Flutter App 扫一扫 (CameraCapturePage)
    App->>App: 识别 "sylogin://qr?id=xxx" 协议前缀
    App->>BE: POST /system/auth/qr/scan { qrId } (携带 App Bearer Token)
    BE->>BE: 校验 PENDING -> 原子更新为 SCANNED，写入 saasUserId/头像
    BE-->>App: 返回 Web 端设备信息 (webIp, webLocation, webUserAgent) & 用户可选租户列表
    App->>App: 跳转「确认登录页」，展示 Web 设备信息与目标租户

    Web->>BE: GET /system/auth/qr/poll?qrId=...&qrSecret=...
    BE-->>Web: 返回 status=SCANNED, avatar, maskedNickname

    Note over App: 用户在 App 点击「确认登录」
    App->>BE: POST /system/auth/qr/confirm { qrId, tenantId } (携带 App Bearer Token)
    BE->>BE: 校验 SCANNED & 同一 saasUserId -> 生成 oneTimeTicket，更新为 CONFIRMED
    BE-->>App: 返回确认成功，App 关闭确认页

    Web->>BE: GET /system/auth/qr/poll?qrId=...&qrSecret=...
    BE-->>Web: 返回 status=CONFIRMED, ticket=oneTimeTicket
    Web->>BE: POST /system/auth/qr/exchange { qrId, qrSecret, ticket }
    BE->>BE: 校验并删除 Redis Key -> 调用 AdminAuthService 签发 Web 端 Token (clientId=tenant)
    BE-->>Web: 返回 AuthLoginRespVO (accessToken, refreshToken, tenantId...)
    Web->>Web: setToken() 并拉取菜单权限进入系统
```

### 2.4 后端接口契约设计（`/admin-api/system/auth/qr/*`）

> `generate`、`poll`、`exchange` 需标注 `@PermitAll` 并加入 `shengyu.tenant.ignore-urls`；`scan`、`confirm`、`cancel` 需校验 App 端 `LoginUser` 登录态（`TokenAuthenticationFilter` 鉴权）。

| 接口 | 方法 | 鉴权 | 入参 | 出参 / 行为 |
| :--- | :--- | :--- | :--- | :--- |
| `/system/auth/qr/generate` | `POST` | `@PermitAll` | 无（服务端取 IP/UA） | `{ qrId, qrSecret, qrContent, expireSeconds }` |
| `/system/auth/qr/poll` | `GET` | `@PermitAll` | `qrId`, `qrSecret` | `{ status, nickname?, avatar?, ticket? }`（支持短轮询或长轮询） |
| `/system/auth/qr/exchange` | `POST` | `@PermitAll` | `{ qrId, qrSecret, ticket }` | `AuthLoginRespVO`（原子消费 `ticket`，签发 Web 端 Token） |
| `/system/auth/qr/scan` | `POST` | 需登录 | `{ qrId }` | `{ webIp, webLocation, webDeviceDesc, tenants? }` |
| `/system/auth/qr/confirm` | `POST` | 需登录 | `{ qrId, tenantId? }` | `Boolean`（仅允许同一 `saasUserId` 确认） |
| `/system/auth/qr/cancel` | `POST` | 需登录 | `{ qrId }` | `Boolean`（置为 `CANCELLED`） |

### 2.5 安全防线设计
1. **防二维码劫持（Session Fixation / CSRF）**：`qrSecret` 仅下发给生成二维码的 Web 浏览器内存，不编码进二维码图片中；`poll` 和 `exchange` 必须同时校验 `qrId + qrSecret`。
2. **防重放与单次消费**：`scan` 使用 Redis Lua 脚本或 `SET`/`WATCH` 确保仅 `PENDING -> SCANNED` 单向流转；`exchange` 校验 `oneTimeTicket` 后立即 `DEL` 删除整个 Key。
3. **协议隔离**：二维码内容采用专用 Scheme（如 `sylogin://qr?id={qrId}&v=1`），Flutter 端 `CameraCapturePage._handleDetect()` 优先拦截该 Scheme 跳转 `QrLoginConfirmPage`，不走普通 URL 浏览器打开逻辑。
4. **越权防护**：`confirm` 与 `cancel` 必须校验当前 App 登录用户的 `saasUserId` 与 `scan` 阶段记录的 `saasUserId` 一致；若指定了 `tenantId`，校验该 `saasUserId` 在目标租户下存在有效的 `AdminUserDO`。

### 2.6 端侧改造清单
- **Flutter 端**：
  1. 在 `CameraCapturePage._handleDetect()`（`lib/features/im/chat/presentation/pages/camera_capture_page.dart`）增加 `sylogin://qr` 解析分支。
  2. 新增 `lib/features/login/presentation/pages/qr_login_confirm_page.dart`（展示 Web 端 IP/设备信息、当前登录租户确认/切换下拉、确认登录 & 取消登录按钮）。
  3. 在 `AuthRemoteDataSource` 补充 `scanQrCode`、`confirmQrLogin`、`cancelQrLogin` 方法。
- **Web 端**：
  1. 重构 `src/views/Login/components/QrCodeForm.vue`：挂载/切入 `QR_CODE` 状态时调用 `generate`，传入 `qrContent` 给 `<Qrcode :text="qrContent" />`，展示「已扫码等待确认」「已过期点击刷新」遮罩状态，确认后调用 `exchange` 完成登录与权限加载。

---

## 三、登录体系其他核心模块重构方案

### 3.1 统一多端认证与设备会话管理
1. **路由与 WhiteList 治理**：
   - 将 `/admin-api/system/auth/refresh-token`、`/app-api/system/auth/refresh-token`、`/admin-api/system/auth/logout`、`/app-api/system/auth/logout` 及新增的 `/qr/generate`、`/qr/poll`、`/qr/exchange` 全部加入 `shengyu.tenant.ignore-urls`。
   - Flutter `app_config.dart` 中 `tenantHeaderWhiteList` 同步补充 `/system/auth/refresh-token`（或在已有 `tenantId` 时透传、无时不强求）。
   - 统一 Flutter 端 `/system/auth/to-tenant` 与 Web 端 `/system/auth/toTenant` 契约，或明确 Flutter 全量迁入 `/app-api/system/auth/*` 并补齐 `AppAuthController` 缺失能力。
2. **设备维度 Token 与精确踢下线**：
   - 在 `system_oauth2_access_token` 与 `OAuth2AccessTokenDO` 中增加 `device_type`、`device_id`、`device_name` 字段。
   - `AdminAuthServiceImpl.logout` 与踢下线服务按 `(userId, deviceType, deviceId)` 精确吊销 Token 并发送 `ImSessionRevokeMessage`，避免单端退出/互踢误伤 Web 端或另一台设备。
   - Flutter 端 `ProfilePage` 退出登录时先调用 `POST /system/auth/logout`（超时兜底 2s），再清理本地存储与 WS。

### 3.2 第三方登录体系重构
1. **修复租户绑定闭环**：
   - 修复 `UserProfileController.getUserProfile()` 传入 `user.getSaasUserId()`。
   - 在 `shengyu-module-system` 新增租户侧 `SocialUserController`（`/admin-api/system/social-user/bind`、`unbind`），从 `SecurityFrameworkUtils.getLoginUser()` 获取 `saasUserId` 与 `UserTypeEnum.ADMIN` 调用 `TenantSocialUserApi`。
   - 修复 Web 端 `UserSocial.vue` 监听 `route.query` 并在绑定后清理 URL 参数与刷新状态。
2. **修复 JustAuth 并发安全与配置扩展**：
   - 重构 `SocialClientServiceImpl.buildAuthRequest()`：每次按需构建或克隆 `AuthConfig`/`AuthRequest` 实例，严禁使用反射原地修改共享对象的 `config`。
   - 若需支持 PC 端微信扫码登录，在 `application*.yaml` 补齐 `justauth.type.WECHAT_OPEN` 配置；若需支持租户自定义独立企微/钉钉应用，评估为 `tenant_social_client` 增加 `tenant_id`（`0` 表示平台默认兜底，非 `0` 表示租户专属）。
3. **移动端第三方登录规划（按需）**：
   - 如需支持微信 App 一键登录 / Apple Sign-In，需在 Flutter `pubspec.yaml` 引入 `fluwx` / `sign_in_with_apple`，并在 `AppAuthController` 补齐 `/social-login`（支持 App 端 `code` / `identityToken` 换取 `SaasUserDO` 登录态）。

### 3.4 第三方系统对接 OAuth2.0 联合登录（SSO Server）重构
1. **多租户上下文与白名单修复（P0）**：
   - 将 `/admin-api/system/oauth2/token` 与 `/admin-api/system/oauth2/check-token` 加入 `shengyu.tenant.ignore-urls`。
   - 在 `OAuth2GrantServiceImpl.grantAuthorizationCodeForAccessToken` 中，消费 `OAuth2CodeDO` 后立即通过 `TenantUtils.execute(codeDO.getTenantId(), ...)` 包裹签发 Token（`refresh_token` 授权同理从 `OAuth2RefreshTokenDO.getTenantId()` 恢复上下文），确保签发出的 `OAuth2AccessTokenDO` 准确绑定所属 `tenant_id`。
2. **协议健壮性与安全加固（P0/P1）**：
   - 修复 `OAuth2GrantServiceImpl` `state` 判等逻辑（双方均 `nullToDefault(..., "")` 后比对）；修复 `OAuth2OpenConvert` `scopes` 空指针及 `UserType` 硬编码。
   - 收紧 `PlatformOAuth2ClientServiceImpl.validOAuthClientFromCache` 的 `redirect_uri` 校验：解析 `URI` 后比对精确 `scheme + host + port` 及路径前缀（或要求精确白名单），杜绝 `https://example.com.evil.com` 开放重定向风险。
   - 修复 `OAuth2OpenController.approveOrDeny` 空 `scope` 绕过问题，确保无有效 `scope` 时不静默签发。
3. **客户端管理收敛与前端 `/sso` 修复（P1）**：
   - 明确 `OAuth2Client` 管理归属：若允许租户自主接入第三方系统，需在 `shengyu-module-system` 补齐租户级 `OAuth2ClientController` 并为 `platform_oauth2_client` 增加 `tenant_id` 隔离；若统一由平台管控，则下线 `shengyu-ui-admin-vue3` 中的 `system/oauth2/client` 404 菜单。
   - 修复前端 `permission.ts` 跳 `/login` 时对 `to.fullPath` 使用 `encodeURIComponent`，登录后使用 `parseURL` 正确还原 `/sso` 的 `path` 与全部 OAuth2 query 参数；重构 `SSOLogin.vue` 在 `getAuthorize()` 填充默认 scopes 后再执行 `autoApprove` 判断，并支持动态权限描述配置。
4. **高级能力扩展（P2）**：
   - 按需实现 `client_credentials` 模式（为 `OAuth2ClientDO` 绑定归属 `tenantId` 与服务账号主体，签发带租户上下文的纯客户端 Token）。

---

### 3.5 半成品闭环与安全加固
1. **Web 端重构**：
   - `LoginForm.vue` / `SocialLogin.vue` / `MobileForm.vue` 统一租户解析策略（支持配置开关决定是否展示租户输入框，未展示时兜底 `getTenantByWebsite`；修复 `finally` 中 `loading.value?.close()` 空安全）。
   - `SocialLogin.vue` 剥离全局共享 `useLoginState()`，改为独立状态控制并补齐异常提示与 `getInfo()` 菜单预加载。
   - 补齐 `ForgetPasswordForm.vue`（手机/邮箱验证码重置 `SaasUserDO` 密码）与 `RegisterForm.vue`（或统一复用租户注册/加入企业流程）；清理 `type: 0` 的 GitHub/Alipay 占位图标。
2. **Flutter 端重构**：
   - 激活 `LoginPage`「手机号登录」Tab，对接 `POST /system/auth/send-sms-code` 与 `POST /system/auth/sms-login`（`scene: 21`）。
   - 增加登录前/多租户场景下的租户选择引导（若同一 `SaasUser` 归属多个租户，支持登录后弹出租户选择或保留默认租户 + 快捷切换）。
   - 冷启动 `AuthBootstrapCoordinator` 可选异步校验本地 Token 有效性，提前刷新临期 Token。
3. **安全加固**：
   - 立即移除基础 `application.yaml` 中的 `sms-code.begin-code: 9999` / `end-code: 9999`，改为仅在 `local`/`dev` profile 按需开启。
   - 将所有密钥（微信、钉钉、DB、AES `api-encrypt`）移出 Git YAML，改用环境变量占位符（`${...}`）。
   - 评估移除 Web 端 `localStorage` 中硬编码 RSA 加密存储密码的做法（改为仅记住用户名，或使用浏览器标准凭证管理）。
