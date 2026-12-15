# 租户端登录体系现状全链路分析

> 本文档详细记录当前 **Web 租户端**、**Flutter 移动端** 与 **后端服务** 的登录认证架构、核心数据模型、请求过滤链及完整时序。

---

## 一、核心身份模型与多租户隔离架构

### 1.1 租户端双层用户模型
后端（`shengyu-module-system`）将「用户全局凭证」与「租户内成员身份」拆分为两张表，实现 **一个账号加入多个企业/租户** 的 SaaS 架构：

1. **全局 SaaS 用户（`SaasUserDO` -> `system_saas_user`）**
   - 源码：`shengyu-module-system-biz/.../dal/dataobject/user/SaasUserDO.java`
   - 继承 `BaseDO`（在 `shengyu.tenant.ignore-tables` 中忽略多租户过滤）。
   - 核心字段：`id`、`username`（邮箱）、`password`（BCrypt）、`mobile`、`openId`、`defaultTenant`（上次登录/切换的默认租户 ID）。
2. **租户内成员用户（`AdminUserDO` -> `system_users`）**
   - 源码：`shengyu-module-system-biz/.../dal/dataobject/user/AdminUserDO.java`
   - 继承 `TenantBaseDO`（SQL 自动注入 `tenant_id = ?`）。
   - 核心字段：`id`、`saasUserId`（关联 `SaasUserDO.id`）、`tenantId`、`deptId`、`status`（`ENABLE` / `DISABLE` / `AWAIT`）、`nickname`、`avatar`、`openAccount`。

### 1.2 平台端与租户端 OAuth2 隔离
| 维度 | 租户端（Admin / App） | 平台运营端（Platform） |
| :--- | :--- | :--- |
| **路由前缀** | `/admin-api/**`、`/app-api/**` | `/platform-api/**` |
| **用户类型** | `UserTypeEnum.ADMIN` (2) | `UserTypeEnum.PLATFORM` |
| **Token 过滤器** | `TokenAuthenticationFilter` -> `SystemAccessTokenVerifier` | `PlatformTokenAuthenticationFilter` -> `PlatformAccessTokenVerifier` |
| **Token 服务与表** | `OAuth2TokenServiceImpl`<br/>`system_oauth2_access_token`（含 `tenant_id`）<br/>`system_oauth2_refresh_token` | `PlatformOAuth2TokenServiceImpl`<br/>`platform_oauth2_access_token`（无 `tenant_id`）<br/>`platform_oauth2_refresh_token` |
| **共享客户端配置表** | 共用 `platform_oauth2_client`（`PlatformOAuth2ClientService`）：<br/>- `tenant`：Web 租户端（注：Flutter 当前实际也走 `/admin-api` 使用该 clientId）<br/>- `tenant_im_uniappx`：当请求 URI 包含 `/app-api/` 时使用 | `default`：平台端默认客户端 |

---

## 二、后端安全与多租户过滤链（`shengyu-core`）

所有进入 `/admin-api/**` 与 `/app-api/**` 的请求依次经过以下核心过滤器：

1. **`TenantContextWebFilter`**（最先执行）：从 HTTP Header 读取 `tenant-id`，写入 `TenantContextHolder`。
2. **`TokenAuthenticationFilter`**：
   - 提取 `Authorization: Bearer <token>`。
   - 调用 `SystemAccessTokenVerifier` -> `OAuth2TokenApi.checkAccessToken(token)`（先查 Redis `OAuth2AccessTokenRedisDAO`，未命中回源 MySQL）。
   - 校验 `WebFrameworkUtils.getLoginUserType(request)` 与 `accessToken.getUserType()` 一致后，构造 `LoginUser`（含 `id`、`saasUserId`、`tenantId`、`userType`）注入 `SecurityContextHolder`。
   - 注解 `@PermitAll` 或 `shengyu.security.permit-all-urls` 配置的接口在无 Token 时放行。
3. **`TenantSecurityWebFilter`**：
   - 若已登录（`LoginUser != null`）：
     - 请求头未传 `tenant-id` 时，自动从 `LoginUser.getTenantId()` 回填 `TenantContextHolder`；
     - 请求头传了 `tenant-id` 但与 `LoginUser.getTenantId()` 不一致，直接返回 `403 "您无权访问该租户的数据"`。
   - 若命中 `shengyu.tenant.ignore-urls` 且 `tenantId == null`：标记 `TenantContextHolder.setIgnore(true)`。
   - 若未命中 `ignore-urls` 且 `tenantId == null`：拦截返回 `400 "请求的租户标识未传递，请进行排查"`；否则校验租户状态与有效期（`tenantFrameworkService.validTenant(tenantId)`）。
4. **`TenantDatabaseInterceptor`**：MyBatis-Plus 插件，自动为非忽略表拼接 `tenant_id = ?` 条件。

---

## 三、Web 租户端（`shengyu-ui-admin-vue3`）登录链路

### 3.1 路由与页面状态机
- 路由（`src/router/modules/remaining.ts`）：
  - `/login` -> `src/views/Login/Login.vue`
  - `/sso` -> `src/views/Login/Login.vue`（触发 `SSOLogin.vue`）
  - `/social-login` -> `src/views/Login/SocialLogin.vue`
- 状态机（`src/views/Login/components/useLogin.ts`）：使用模块级单例 `currentState = ref(LoginStateEnum.LOGIN)` 控制 `LoginForm`、`MobileForm`、`QrCodeForm`、`RegisterForm`、`SSOLogin` 的 `v-show` 显隐。
- 路由守卫（`src/permission.ts`）：白名单 `['/login', '/social-login', '/auth-redirect', '/bind', '/register', '/oauthLogin/gitee']`（注意 `/sso` 不在白名单中）。已登录态访问非白名单路由且菜单未加载时，调用 `GET /system/auth/get-permission-info` 拉取用户信息与动态路由。

### 3.2 账号密码登录 + 验证码 + 选租户时序

```mermaid
sequenceDiagram
    actor U as 用户
    participant Web as LoginForm.vue / Axios
    participant BE as AuthController & AdminAuthServiceImpl
    participant DB as SaasUser / AdminUser / OAuth2Token

    U->>Web: 打开 /login
    Web->>BE: GET /system/tenant/get-by-website?website=location.host
    BE-->>Web: 返回租户信息 (若命中则写入 localStorage TENANT_ID)
    U->>Web: 输入账号密码，点击登录
    opt VITE_APP_CAPTCHA_ENABLE !== 'false'
        Web->>BE: POST /system/captcha/get
        BE-->>Web: 返回滑块/点选图片与 token
        U->>Web: 完成滑块验证
        Web->>BE: POST /system/captcha/check
        BE-->>Web: 校验通过，回调 success(params)
    end
    Web->>BE: POST /system/auth/login (username, password, captchaVerification)
    BE->>DB: 1. SaasUserService 校验邮箱与 BCrypt 密码
    BE->>DB: 2. TenantUtils.executeIgnore 查询所有关联 AdminUserDO
    BE->>BE: 3. 优先选 defaultTenant (ENABLE)，否则选首个 ENABLE 租户
    BE->>DB: 4. 激活 AWAIT 状态用户，更新 SaasUser.defaultTenant
    BE->>DB: 5. OAuth2TokenService 生成 accessToken & refreshToken (clientId=tenant)
    BE-->>Web: 返回 TokenType (accessToken, refreshToken, tenantId, deptId...)
    Web->>Web: setToken() 存入 localStorage
    Web->>BE: GET /system/auth/get-permission-info (携带 Bearer + tenant-id)
    BE-->>Web: 返回用户、角色、菜单路由
    Web->>U: 跳转首页或 redirect 目标页
```

### 3.3 第三方社交登录与绑定链路（JustAuth）

1. **发起授权**：用户在 `LoginForm.vue` 点击第三方图标（当前仅配置钉钉 `type=20`、企业微信 `type=30`），调用 `GET /system/auth/social-auth-redirect?type=...&redirectUri=...`。
   - 后端 `SocialClientServiceImpl.buildAuthRequest()` 从 `AuthRequestFactory` 获取 `AuthRequest`，并用 `tenant_social_client` 表中的 `(socialType, userType)` 配置覆盖后生成授权跳转 URL（`state` 缓存在 Redis `social_auth_state:`，TTL 24h）。
2. **回调处理（`SocialLogin.vue`）**：
   - 第三方回调 `/social-login?type=...&code=...&state=...`。
   - 页面挂载后先自动调用 `POST /system/auth/social-login`。
   - 若该社交账号已在 `tenant_social_user_bind` 中绑定了 `saasUserId`（`userType=ADMIN`），后端直接执行 `getLoginAdminUser` 签发 Token 并跳转首页。
   - 若未绑定（后端抛出 `AUTH_THIRD_LOGIN_NOT_BIND`），`SocialLogin.vue` 停留在当前页展示账密表单，用户输入租户名、账号、密码后调用 `POST /system/auth/login`（附带 `socialType`、`socialCode`、`socialState`），后端校验账密成功后复用缓存的 `SocialUserDO` 完成绑定并签发 Token。

### 3.4 OAuth2.0 联合登录（SSO Server）
系统同时作为 **OAuth2.0 Authorization Server** 对外提供联合登录能力，客户端配置全局存储在 `platform_oauth2_client`（由平台端 `PlatformOAuth2ClientController` 管理，`shengyu-module-system` 通过 `PlatformOAuth2ClientApi` 读取）。

1. **授权页与授权码签发（`SSOLogin.vue` -> `OAuth2OpenController`）**：
   - 第三方应用引导用户跳转 `/sso?response_type=code&client_id=...&redirect_uri=...&state=...&scope=...`（若未登录则先跳 `/login`）。
   - 若携带 `scope`，前端先尝试静默自动授权 `POST /system/oauth2/authorize (auto_approve=true)`；否则调用 `GET /system/oauth2/authorize?clientId=...` 渲染应用信息与权限列表，用户确认后由 `OAuth2GrantServiceImpl.grantAuthorizationCodeForCode()` 通过 `OAuth2CodeServiceImpl` 生成单次有效授权码（`system_oauth2_code`，TTL 5 分钟）并拼接至 `redirect_uri` 重定向。
2. **令牌换取与校验（`OAuth2OpenController`）**：
   - 第三方服务端携带 HTTP Basic Auth（`client_id:client_secret`）调用 `POST /admin-api/system/oauth2/token`（支持 `authorization_code`、`password`、`refresh_token`；`client_credentials` 未实现），以及 `POST /check-token`、`DELETE /token`。
3. **用户信息与权限校验（`OAuth2UserController`）**：
   - 第三方凭 `access_token` 调用 `GET /admin-api/system/oauth2/user/get` / `PUT /update`，由 `@PreAuthorize("@ss.hasScope('user.read')")`（`SecurityFrameworkServiceImpl.hasScope` 校验 `LoginUser.scopes`）放行。

### 3.5 Web 端 Axios 拦截与 401 刷新（`src/config/axios/service.ts`）
- 请求拦截器：白名单 `['/login', '/refresh-token']` 跳过 `Authorization`；当 `VITE_APP_TENANT_ENABLE === 'true'` 且本地存在 `TENANT_ID` 时注入 `tenant-id`；支持 `VITE_APP_API_ENCRYPT_ENABLE` AES 加解密（`X-Api-Encrypt`）。
- 响应拦截器：遇到 `code === 401` 时使用 `isRefreshToken` 锁与 `requestList` 队列，调用 `POST /system/auth/refresh-token?refreshToken=...` 刷新后重放队列请求；刷新失败则弹窗提示并清理本地缓存跳回登录页。

---

## 四、Flutter 移动端（`shengyu-ui-admin-flutter`）登录与会话链路

> **关键发现**：Flutter 端当前请求的接口前缀是 `/admin-api/system/...`（复用 Web 租户端 `AuthController`），**未使用**后端预留的 `/app-api/system/auth/...`。

### 4.1 账号密码登录与冷启动恢复
1. **登录流程（`LoginPage` -> `LoginController` -> `LoginUseCase`）**：
   - 若当前已存在登录态，先断开 IM WebSocket 并调用 `SessionCleanupService.forceClearAllUserScopes()` 清理旧用户作用域。
   - 读取 `DeviceInfoService`（`deviceId`、`deviceType`: 1=Web/2=iOS/3=Android、`deviceName`、`clientVersion`）。
   - 调用 `POST /system/auth/login`（无验证码、无登录前租户选择）。
   - 调用 `GET /system/auth/get-permission-info` 获取 `userId`。
   - 通过 `AuthSessionController.saveSession()` 将 `accessToken`/`refreshToken` 加密存入 `FlutterSecureStorage`，元数据存入 `SharedPreferences`。
   - 异步注册推送设备、请求本地通知权限，并 `warmStart()` 预热会话列表后跳转 `RouteNames.conversations`。
2. **冷启动恢复（`AppBootstrapProvider` -> `AuthBootstrapCoordinator`）**：
   - 从 `TokenStorage` 恢复 `AuthSession` 并初始化 `Dio`（**冷启动不主动向后端校验 Token 有效性**，依赖首个 API 或 WS 鉴权懒校验）。
   - `appRouterProvider` 监听 `authSessionProvider`，未登录强制重定向 `/login`，已登录跳过 `/login` 进入会话列表。

### 4.2 网络拦截、单飞刷新与多租户切换
- **双通道拦截（`AuthInterceptor`）**：同时拦截 **HTTP 401** 与 **HTTP 200 下 JSON `code == 401`**。
- **单飞刷新锁（`RefreshTokenCoordinator` + `AuthRefreshService`）**：并发 401 请求共用同一个 `_inflightRefresh` Future；刷新成功后校验会话快照是否已切换（`_isCurrentSession`），再更新 `Authorization` 和 `tenant-id` 重放原请求（`extra['retried'] = true` 防止死循环）。仅当刷新接口返回 `ApiException` `400` 或 `401` 时才清空会话，避免弱网误登出。
- **多租户切换（`TenantSwitchService`）**：登录后可在个人中心调用 `GET /system/user/get-my-tenant-list` 与 `POST /system/auth/to-tenant`，切换成功后清空本地 Drift 数据库（`ImDatabase.instance.clearAllTables()`）、内存缓存与 Prefs，并重连 WebSocket。

### 4.3 IM WebSocket 鉴权与踢下线联动
- **`SocketSessionCoordinator`**：监听 `authSessionProvider` 变化，自动触发 WS `connect()` + `AUTH_REQ`（`SocketAuthPayloadBuilder` 携带 `accessToken`、`tenantId`、`deviceType`、`deviceId`、`deviceName`、`clientVersion`、`locale`）或 `reauth()`。
- **后端鉴权（`WebSocketAuthServiceImpl`）**：通过 `OAuth2TokenService.checkAccessToken()` 校验 Token 并返回 `WebSocketUser(userId, userType, tenantId)`。
- **下行会话控制（`AuthSessionBinding`）**：
  - 收到 `tokenRenewSuggested`：触发 `RefreshTokenCoordinator` 静默续期。
  - 收到 `sessionInvalidated` / `sessionLoggedOut` / `sessionRevoked` / `sessionReauthRequired`：强制挂断 LiveKit 通话、断开 WS、清空会话。
  - 收到 `sessionKicked`：挂断通话并弹出不可取消的 `KickedDialog`（若 App 在后台则通过 `WidgetsBindingObserver` 延迟到回到前台时弹窗），确认后清理会话并跳转登录页。

---

## 五、核心接口与数据表汇总

### 5.1 后端核心数据表
| 表名 | 所属模块 | 多租户隔离 | 用途 |
| :--- | :--- | :--- | :--- |
| `system_saas_user` | system | 忽略（全局） | 存储全局邮箱、密码、手机号、`defaultTenant` |
| `system_users` | system | 强隔离（`tenant_id`） | 租户内成员信息、`saasUserId`、`deptId`、`status` |
| `system_oauth2_access_token` | system | 含 `tenant_id` | 租户端访问令牌（同步缓存于 Redis） |
| `system_oauth2_refresh_token` | system | 含 `tenant_id` | 租户端刷新令牌 |
| `system_oauth2_code` | system | 含 `tenant_id` | OAuth2 授权码（5 分钟 TTL，单次消费） |
| `system_oauth2_approve` | system | 含 `tenant_id` | OAuth2 用户授权记录（30 天 TTL） |
| `platform_oauth2_client` | platform | 忽略（全局） | OAuth2 客户端配置（`tenant` / `tenant_im_uniappx` / `default` / 第三方应用） |
| `tenant_social_client` | platform | 忽略（全局） | 第三方登录应用配置，按 `(userType, socialType)` 唯一 |
| `tenant_social_user` | platform | 忽略（全局） | 第三方用户信息（openid、token、昵称、头像等） |
| `tenant_social_user_bind` | platform | 忽略（全局） | `saasUserId` 与 `socialUserId` 绑定关系 |

### 5.2 关键端点与 Client 覆盖矩阵
| 端点（`/system/...`） | 后端 Controller | Web 端 | Flutter 端 | 备注 |
| :--- | :--- | :---: | :---: | :--- |
| `POST /auth/login` | `AuthController` / `AppAuthController` | ✅ | ✅ | App 端接口绕过图形验证码 |
| `POST /auth/logout` | `AuthController` / `AppAuthController` | ✅ | ❌ | Flutter 端仅本地清理，未调服务端 |
| `POST /auth/refresh-token` | `AuthController` / `AppAuthController` | ✅ | ✅ | 未在 `tenant.ignore-urls` 中（隐患） |
| `GET /auth/get-permission-info` | `AuthController` / `AppAuthController` | ✅ | ✅ | 获取用户、角色、菜单 |
| `POST /auth/send-sms-code` & `sms-login` | `AuthController` / `AppAuthController` | ✅ | ❌ | Flutter 仅静态 UI 占位 |
| `GET /auth/social-auth-redirect` & `POST /social-login` | 仅 `AuthController` | ✅ | ❌ | `AppAuthController` 缺失 |
| `POST /auth/toTenant` (`to-tenant`) | `AuthController` (`AppAuthController`) | ✅ | ✅ | 命名大小写不统一 |
| `POST /captcha/get` & `check` | `CaptchaController` | ✅ | ❌ | Flutter 无验证码 UI |
| `GET /tenant/get-by-website` & `get-id-by-name` | `TenantController` | ✅ | ❌ | Flutter 无登录前租户解析 |
| `GET/POST /oauth2/authorize`、`POST /token`、`check-token`、`GET /user/get` | `OAuth2OpenController` / `OAuth2UserController` | ✅ | ❌ | 第三方系统 OAuth2.0 联合登录（存在多租户拦截等阻断 Bug） |
