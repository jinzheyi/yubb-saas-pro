# 平台端登录体系调研、安全审计与租户动态登录配置方案

> 本文档记录 **平台运营端（`shengyu-ui-platform-vue3` + `shengyu-module-platform`）** 登录体系的全链路调研结果、安全漏洞与半成品修复方案，以及 **「平台端动态配置租户登录方式（默认邮箱为主、无需重启）」** 的架构设计。

---

## 一、平台端登录体系现状与问题审计

### 1.1 高危安全漏洞与阻断级 Bug（P0）
| 编号 | 位置 | 现象与风险 | 修复方案 |
| :--- | :--- | :--- | :--- |
| **P0-1** | `PlatformAuthServiceImpl.java:100-124` | `sendSmsCode()` 与 `smsLogin()` 中的 `smsCodeApi.sendSmsCode` / `useSmsCode` 被 `//todo` 注释掉，且 `smsLogin()` 未校验用户 `CommonStatusEnum.ENABLE` 状态。任意人员知道平台用户手机号即可用任意验证码登录，甚至禁用账号也能登录。 | 立即恢复 `smsCodeApi` 调用与用户启用状态校验。 |
| **P0-2** | `shengyu-ui-platform-vue3/src/config/axios/service.ts:47-53` | 请求拦截器 `whiteList.some(...)` 中 `config.url.indexOf(v) > -1` 未放在 `if` 条件中，导致第一轮循环即无条件执行 `return (isToken = false)`，彻底失效白名单并覆盖 `headers.isToken === false`。 | 修正 `if (config.url && config.url.indexOf(v) > -1)` 条件判断，清理冗余 `await` 与死代码 `code === 401`。 |
| **P0-3** | `LoginForm.vue:255` & `SocialLogin.vue:289` | `finally` 中无条件调用 `loading.value.close()`，校验失败或异常发生在 `ElLoading.service(...)` 赋值前会抛出 `TypeError`。 | 改为 `loading.value?.close()`。 |

### 1.2 前后端不匹配与半成品（P1）
1. **前端存在但后端未实现的社交登录**：`shengyu-ui-platform-vue3` 的 `api/login/index.ts` 与 `SocialLogin.vue` 调用 `/system/auth/social-login`、`/social-auth-redirect`，但 `PlatformAuthController` 并未提供这两个接口；`PlatformUserProfileController` 也未填充 `UserProfileRespVO.socialUsers`。平台端通常为内部运营人员使用，应清理未启用的社交登录占位或明确定位。
2. **`QrCodeForm.vue`、`RegisterForm.vue`、`ForgetPasswordForm`**：平台端 `QrCodeForm.vue` 与 `RegisterForm.vue` 均为空壳占位（且 `LoginForm.vue` 模板中已注释掉入口）；`t('login.forgetPassword')` 无点击事件与组件。
3. **`MobileForm.vue` 缺陷**：发送验证码前未校验手机号、无防连点、卸载未清理 `setInterval`、登录后未预加载 `userStore`/`dictStore` 且未处理 SSO 回跳。
4. **`PlatformOAuth2TokenServiceImpl.refreshAccessToken`**：缺少 `@Transactional` 注解；`PlatformAuthController.getPermissionInfo` 当 `user == null` 时直接返回 `null` 而非 `success(null)`。
5. **`auth.ts` 密文覆盖与冗余读取**：`setLoginForm` 直接修改响应式 `loginForm.password` 为密文；`getAccessToken` 重复查询相同 key。

---

## 二、租户端登录方式动态配置方案（平台端实时配置，无需重启）

### 2.1 业务背景与默认策略
因短信成本原因，当前租户端以 **邮箱账号密码登录** 为第一主入口，配套的 **找回密码、注册** 也应优先支持 **邮箱验证码**，同时允许平台管理员在后台菜单中随时切换配置，**实时生效、无需重启服务**。

### 2.2 配置存储与契约（复用 `infra_config`）
- **配置 Key**：`tenant.login.config`（分类 `login`，`visible = true`）
- **默认 JSON（未配置时代码自动兜底，零 SQL 迁移成本）**：
  ```json
  {
    "primaryLoginMode": "email",
    "enableEmailLogin": true,
    "enableSmsLogin": false,
    "enableQrLogin": true,
    "enableSocialLogin": true,
    "resetPasswordMode": "email",
    "registerMode": "email"
  }
  ```
- **字段说明**：
  - `primaryLoginMode`：第一主登录方式（`email` 邮箱密码 / `mobile` 手机验证码）
  - `enableEmailLogin` / `enableSmsLogin` / `enableQrLogin` / `enableSocialLogin`：各登录入口开关
  - `resetPasswordMode`：找回密码验证通道（`email` 邮箱验证码 / `mobile` 短信验证码）
  - `registerMode`：自助注册验证通道（`email` 邮箱验证码 / `mobile` 短信验证码）

### 2.3 全链路改造点
1. **基础设施层（`shengyu-module-infra`）**：新增 `ConfigApi` 与 `ConfigApiImpl`，提供 `getConfigValueByKey(key)` 与 `saveOrUpdateConfig(reqDTO)`，供 `platform` 和 `system` 模块跨模块读写 `infra_config`。
2. **平台端配置菜单（`shengyu-module-platform` + `shengyu-ui-platform-vue3`）**：
   - 新增 `TenantLoginConfigController`（`/platform-api/system/tenant-login-config/{get,update}`）。
   - 新增可视化配置页面 `views/system/tenantLoginConfig/index.vue`（带 `?` 悬停说明），并在 `views/infra/config/index.vue` 顶部提供快捷入口按钮，无需额外配菜单即可立即使用。
3. **租户端公开读取与邮箱重置密码（`shengyu-module-system`）**：
   - 新增 `GET /admin-api/system/auth/login-config` 与 `GET /app-api/system/auth/login-config`（`@PermitAll` + `@TenantIgnore`）。
   - 泛化 `AppEmailVerificationService` 支持按场景（`REGISTER` / `RESET_PASSWORD`）发送与校验 6 位邮箱验证码，新增 `POST /system/auth/send-reset-email-code`，并升级 `POST /system/auth/reset-password` 同时支持邮箱验证码与短信验证码重置密码。
4. **租户 Web 端 & Flutter 端自适应**：
   - Web `Login.vue` / `LoginForm.vue` / `ForgetPasswordForm.vue` 与 Flutter `LoginPage` 启动时拉取 `/system/auth/login-config`，动态控制登录 Tab、找回密码通道（默认邮箱）及第三方/扫码入口显隐。
