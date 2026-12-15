# 登录体系重构与落地迭代追踪（Iteration Tracker）

> 本文档用于持续追踪 **租户端登录体系重构、OAuth2.0 联合登录修复、配置体验优化及 Flutter App 扫码登录** 的落地进度。每次迭代完成后更新状态与验证结果，作为后续连续开发的上下文基准。

---

## Iteration 1：P0 止血、OAuth2 多租户修复与配置表单引导优化（本轮启动）

### 目标
消除阻断性多租户/安全 Bug，修复社交账号查询 ID 错误，并为 OAuth2 / 社交应用配置表单补齐 `?` 悬停提示与示例值。

### 任务清单
- [x] **1.1 后端 `tenant.ignore-urls` 与 OAuth2 多租户上下文修复**
  - `shengyu-server/src/main/resources/application.yaml`：将 `/admin-api/system/auth/refresh-token`、`/logout`、`/oauth2/token`、`/oauth2/check-token` 及 `/app-api` 对应接口纳入 `shengyu.tenant.ignore-urls`；清理 `permit-all_urls` 拼写错误。
  - `OAuth2GrantServiceImpl.java`：`grantAuthorizationCodeForAccessToken` 消费 `OAuth2CodeDO` 后通过 `TenantUtils.execute(codeDO.getTenantId(), ...)` 签发 Token；修复 `state` 缺省判等（`null` vs `""`）。
  - `OAuth2TokenServiceImpl.java`：`refreshAccessToken` 通过 `TenantUtils.execute(refreshTokenDO.getTenantId(), ...)` 恢复租户上下文。
- [x] **1.2 后端 `UserProfileController` 社交用户 ID 修复**
  - `UserProfileController.java`：`getUserProfile()` 改为传入 `user.getSaasUserId()` 查询 `socialUserApi.getSocialUserList(...)`。
- [x] **1.3 配置表单 `?` 悬停提示与示例值优化（Platform & Admin Vue3）**
  - `shengyu-ui-platform-vue3/.../oauth2/client/ClientForm.vue` & `shengyu-ui-admin-vue3/.../oauth2/client/ClientForm.vue`：修复 `prop="secret"` -> `prop="clientId"`，修复 `refreshTokenValiditySeconds` 默认值 `43200 -> 2592000`（30天），为全部晦涩字段增加 `<el-tooltip>` `?` 提示与示例 `placeholder`。
  - `shengyu-ui-platform-vue3/.../social/client/SocialClientForm.vue` & `shengyu-ui-admin-vue3/.../social/client/SocialClientForm.vue`：为 `socialType`、`userType`、`clientId`、`clientSecret`、`agentId` 增加 `?` 提示与示例值。
- [x] **1.4 Web 端登录弹窗空安全止血**
  - `LoginForm.vue` 与 `SocialLogin.vue`：`finally` 中 `loading.value.close()` 改为 `loading.value?.close()`。

---

## Iteration 2：Web 登录/SSO/社交绑定闭环修复 + Flutter 登出对齐

### 目标
修复 Web 端登录表单运行时崩溃与 `/sso` 跳转丢参问题，补齐租户侧 `SocialUserController`，对齐 Flutter 退出登录。

### 任务清单
- [x] **2.1 后端补齐与安全加固**
  - 在 `shengyu-module-system` 新增租户侧 `SocialUserController`（`/admin-api/system/social-user/bind`、`unbind`）。
  - 修复 `SocialClientServiceImpl.buildAuthRequest` 反射改写共享对象线程安全问题（优先构造独立 `AuthRequest` 实例）。
  - 收紧 `PlatformOAuth2ClientServiceImpl` `redirect_uri` 校验，按协议/主机/端口与路径边界精确匹配，防止前缀开放重定向。
  - 移除基础 `application.yaml` 中写死的 `sms-code: 9999`（改为环境变量占位符默认 `100000`~`999999`）。
- [x] **2.2 Web 端修复**
  - 修复 `SocialLogin.vue` `tryLogin()` 空 `code` 拦截与异常兜底。
  - 修复 `permission.ts` 跳 `/login` 时对 `to.fullPath` 做 `encodeURIComponent` 编码及登录后还原 `/sso` `basePath + query`；修复 `SSOLogin.vue` 在 `getAuthorize()` 之后执行 `autoApprove` 判断与 `scopes` 清理。
  - 修复 `UserSocial.vue` 监听 `route.query`，绑定成功后刷新列表并清理 URL 参数。
- [x] **2.3 Flutter 端修复**
  - `SessionCleanupService.clearAndRedirectToLogin` 退出登录时先调用 `POST /system/auth/logout`（带 2s 超时兜底）。
  - `app_config.dart` `tenantHeaderWhiteList` 同步补充 `/system/auth/refresh-token` 与 `/system/auth/logout`。

---

## Iteration 3：Flutter App 仿微信扫码登录 Web 端（核心新特性）

### 目标
打通「Web 展示二维码 → Flutter App 扫一扫确认 → Web 自动登录」全链路。

### 任务清单
- [x] **3.1 后端扫码登录服务与接口**
  - 新增 `AuthQrController`（`/admin-api/system/auth/qr/{generate,poll,exchange,scan,confirm,cancel}`）与 Redis 状态机（`PENDING -> SCANNED -> CONFIRMED / CANCELLED / EXPIRED`），复用 `AdminAuthService.loginBySaasUserId()` 签发目标租户 Token。
  - 已将 `/admin-api/system/auth/qr/{generate,poll,exchange}` 纳入 `shengyu.tenant.ignore-urls` 与 `@PermitAll` + `@TenantIgnore`。
- [x] **3.2 Flutter App 端改造**
  - `CameraCapturePage._handleDetect()` 优先拦截 `sylogin://qr?id=...`。
  - 新增 `QrLoginConfirmPage`（展示 Web IP/设备信息、多租户选择下拉、确认/取消按钮）并注册 `RouteNames.qrLoginConfirm`。
  - `AuthRemoteDataSource` 补充 `scanQrCode`、`confirmQrLogin`、`cancelQrLogin`。
- [x] **3.3 Web 端改造**
  - `src/api/login/index.ts` 新增 `generateQrCode`、`pollQrCode`、`exchangeQrLogin`。
  - 重构 `QrCodeForm.vue`：生成二维码、每 2s 轮询状态、已扫码头像/昵称展示、过期/取消刷新、确认后兑换 Token 并预加载用户权限。

---

## Iteration 4：多端设备级会话治理与半成品功能补全

### 目标
实现按 `deviceType`/`deviceId` 精准踢下线，补全 Web 找回密码/注册、Flutter 手机号登录及移动端第三方登录规划。

### 任务清单
- [x] **4.1 设备级会话元数据与精准踢下线**
  - `AdminAuthServiceImpl` 通过 Redis（`auth:token:device:{accessToken}`）缓存 `deviceType`/`deviceId` 元数据并在 `logout()` 时填充至 `ImSessionRevokeMessage`（无表结构破坏性变更，消除原 `TODO`）。
- [x] **4.2 后端与 Web 端忘记密码闭环 + 占位清理**
  - 后端新增 `POST /system/auth/reset-password`（`@PermitAll` + `tenant.ignore-urls`）及 `SaasUserService.updateUserPassword`。
  - Web 端新增 `ForgetPasswordForm.vue` 并挂载至 `Login.vue`，绑定 `LoginForm.vue`「忘记密码」点击事件，同时清理未配置的 GitHub/Alipay `type: 0` 占位。
- [x] **4.3 Flutter 端手机号验证码登录**
  - `AuthRemoteDataSource` 补充 `sendSmsCode`、`smsLogin`；`LoginUseCase`、`LoginPageState`、`LoginController` 支持账密与手机验证码双模式切换及 60s 倒计时。
  - `LoginPage` 激活「手机号登录」Tab 交互。
- [ ] **4.4 生态扩展（按需排期）**
  - 接入 `WECHAT_OPEN`（PC 微信扫码）与 Flutter 原生微信/Apple 登录（需开放平台申请独立 AppID/Secret 后启用）。

---

## Iteration 5：平台端动态配置租户登录方式（默认邮箱为主，无需重启）

### 任务清单
- [x] **5.1 基础设施与平台配置菜单**
  - `shengyu-module-infra`：新增 `ConfigApi` 与 `ConfigApiImpl` 供跨模块实时读写 `infra_config`（`tenant.login.config`）。
  - `shengyu-module-platform`：新增 `TenantLoginConfigController`（`/platform-api/system/tenant-login-config/{get,update}`）。
  - `shengyu-ui-platform-vue3`：新增 `views/system/tenantLoginConfig/index.vue` 可视化配置页（含 `?` 悬停说明），并在 `views/infra/config/index.vue` 增加「租户登录方式配置」快捷弹窗入口。
- [x] **5.2 租户端公开读取与邮箱验证码重置密码**
  - `AppEmailVerificationService` 泛化支持 `REGISTER` / `RESET_PASSWORD` 多场景隔离。
  - `AuthController` & `AppAuthController` 新增 `GET /login-config`、`POST /send-reset-email-code`，升级 `POST /reset-password` 同时支持邮箱验证码与短信验证码（已纳入 `shengyu.tenant.ignore-urls`）。
- [x] **5.3 租户 Web 端 & Flutter 端动态适配**
  - Web `useLogin.ts`、`Login.vue`、`LoginForm.vue`、`ForgetPasswordForm.vue` 启动加载 `/system/auth/login-config`，动态控制各登录入口显隐与找回密码通道（默认邮箱）。
  - Flutter `LoginController`、`LoginPage` 启动拉取 `/system/auth/login-config`，按配置动态控制「手机号登录」Tab 显隐（默认隐藏以邮箱为主）。

---

## Iteration 6：平台端登录体系安全修复与优化

### 任务清单
- [x] **6.1 平台后端安全修复**
  - `PlatformAuthServiceImpl.java`：恢复 `sendSmsCode` 与 `smsLogin` 的 `smsCodeApi` 验证码校验，并补充 `CommonStatusEnum.ENABLE` 禁用状态校验（修复免密登录高危漏洞）。
  - `PlatformOAuth2TokenServiceImpl.java`：`refreshAccessToken` 补充 `@Transactional`。
  - `PlatformAuthController.java`：`getPermissionInfo()` 用户不存在时返回 `success(null)`。
- [x] **6.2 平台前端修复**
  - `shengyu-ui-platform-vue3/src/config/axios/service.ts`：修复请求拦截器 `whiteList.some(...)` 条件失效 Bug，移除冗余 `await` 与死代码。
  - `shengyu-ui-platform-vue3/src/utils/auth.ts`：修复 `setLoginForm()` 原地修改响应式密码为密文的隐患及冗余 `wsCache.get`。
  - `LoginForm.vue` / `SocialLogin.vue`：`finally` 中改为 `loading.value?.close()`；`permission.ts` 同步修复 `/sso` 跳转编码与回跳参数还原。
