# 租户端登录体系半成品、已知缺陷与优化项审计清单

> 本文档按 **严重程度（P0 阻断 / P1 重要 / P2 优化）** 系统梳理 Web 租户端、Flutter 移动端及后端在登录认证链路上的半成品、Bug、安全隐患与架构债，所有条目均附带精确源码定位。

---

## 一、P0 级：阻断性 Bug 与高危安全边界漏洞

### 1.1 租户侧社交账号绑定/解绑链路完全断裂（后端 + Web）
- **问题 1（传错用户 ID）**：`UserProfileController.java` 第 76 行调用 `socialUserApi.getSocialUserList(user.getId(), UserTypeEnum.ADMIN.getValue())`，传入了租户成员 ID（`AdminUserDO.id`），直接违背第 75 行注释 `"之前存入的是SaaS体系用户id，不能使用租户用户id"`（应传 `user.getSaasUserId()`）。
- **问题 2（租户侧控制器缺失）**：`shengyu-module-platform` 中存在 `PlatformSocialUserController`，但 **`shengyu-module-system` 中没有对应的 `SocialUserController`**。Web 端个人中心 `UserSocial.vue` 调用的 `POST /system/social-user/bind` 和 `DELETE /system/social-user/unbind` 在租户端无法路由到正确的租户用户绑定服务。
- **问题 3（Web 端回调监听缺陷）**：`src/views/Profile/components/UserSocial.vue` 第 105 行 `watch(() => route, ...)` 监听了整个 `route` 对象引用而非 `() => route.query`，且绑定成功后未清理 URL 中的 `code`/`state` 并刷新列表。

### 1.2 `/refresh-token` 与 `/logout` 漏出 `shengyu.tenant.ignore-urls`
- **定位**：`shengyu-server/src/main/resources/application.yaml`（`shengyu.tenant.ignore-urls` 配置）。
- **现象**：`/admin-api/system/auth/refresh-token`、`/app-api/system/auth/refresh-token`、`/admin-api/system/auth/logout`、`/app-api/system/auth/logout` 均**未加入**租户忽略白名单。
- **后果**：当客户端调用刷新 Token 或在 Token 已过期状态下调用退出登录时，若请求头未携带 `tenant-id`，会被 `TenantSecurityWebFilter` 直接拦截并返回 `400 "请求的租户标识未传递，请进行排查"`（Flutter `app_config.dart` 第 413-419 行也未将 `refresh-token` 纳入 `tenantHeaderWhiteList`）。

### 1.3 JustAuth `buildAuthRequest` 并发线程安全隐患
- **定位**：`shengyu-module-platform-biz/.../service/social/SocialClientServiceImpl.java`（`buildAuthRequest(socialType, userType)`）。
- **现象**：通过 `authRequestFactory.get(...)` 获取 `AuthRequest` 实例（可能为工厂缓存的单例），随后使用 `ReflectUtil.setFieldValue(request, "config", newAuthConfig)` 直接原地修改其内部 `config` 字段。
- **后果**：在高并发或不同 `userType`（`ADMIN` vs `PLATFORM`）同时触发第三方授权时存在竞态条件，可能导致配置串用。

### 1.4 生产/基础配置中硬编码万能验证码与明文密钥
- **定位**：`shengyu-server/src/main/resources/application.yaml`、`application-local.yaml`、`application-dev.yaml`。
- **现象**：
  - 基础 `application.yaml` 中写死了 `sms-code.begin-code: 9999`、`end-code: 9999`，若线上环境未显式覆盖，所有短信验证码将固定为 `9999`（高危安全漏洞）。
  - `application.yaml` 中写死了 `api-encrypt` AES 密钥；`application-local.yaml` / `application-dev.yaml` 中提交了明文微信 `app-id`/`secret`、JustAuth `client-id`/`client-secret` 及数据库密码。

### 1.5 Web 端登录表单 `finally` 空指针崩溃与租户解析缺失
- **定位**：
  - `src/views/Login/components/LoginForm.vue`（第 168、177、204-209、275、285-295 行）
  - `src/views/Login/components/MobileForm.vue`（第 13、91、187 行）
  - `src/views/Login/SocialLogin.vue`（第 247-259、306、312 行）
- **现象**：
  1. `LoginForm.vue`（275 行）和 `SocialLogin.vue`（312 行）在 `finally` 中无条件调用 `loading.value.close()`；若表单校验失败或异常发生于 `ElLoading.service(...)` 赋值前，`loading.value` 为 `undefined`，直接抛出 `TypeError`。
  2. `LoginForm.vue` 定义了 `tenantName` 校验规则和 `getTenantId()` 方法但模板中无输入框且从未调用 `getTenantId()`，完全依赖 `onMounted` 的 `getTenantByWebsite(location.host)`；若未配置域名映射（如 `localhost` 或新域名），登录及社交登录均无法自动获取 `tenant-id`。
  3. `MobileForm.vue` 导入了 `getTenantIdByName` 但同样无租户输入框且未解析 `tenantId`。

---

## 二、P1 级：半成品功能与跨端能力缺失

| 模块 | 半成品 / 缺失项 | 精确位置与现状 | 影响 |
| :--- | :--- | :--- | :--- |
| **Web 扫码登录** | `QrCodeForm.vue` 为空壳 | `src/views/Login/components/QrCodeForm.vue`：`<Qrcode :logo="logoImg" />` 未传 `text`（默认渲染 `"null"`），无后端生成/轮询/WS 接口。 | 无法使用扫码登录 |
| **Web 注册** | `RegisterForm.vue` 无实际提交逻辑 | `src/views/Login/components/RegisterForm.vue:130-141`：`loginRegister()` 仅做表单校验和 `loading` 切换，无 API 调用、无发送验证码按钮。 | 租户/用户无法在 Web 端注册 |
| **Web 找回密码** | `ForgetPasswordForm` 组件完全缺失 | `LoginFormTitle.vue:17` 和 `LoginStateEnum.RESET_PASSWORD` 均已定义，但无组件文件；`LoginForm.vue:51` 与 `SocialLogin.vue:115` 的「忘记密码」链接无 `@click` 事件。 | 忘记密码入口点击无反应 |
| **Web 第三方占位** | GitHub / Alipay 占位未配置 | `LoginForm.vue:185-190`：`socialList` 中 GitHub 和 Alipay 的 `type: 0`，点击仅提示未配置。 | 影响专业度与用户预期 |
| **Flutter 手机登录** | 「手机号登录」静态文本占位 | `lib/features/login/presentation/pages/login_page.dart:175-190`：仅在 `Row` 中渲染 `strings.phoneLogin` 文本，无 `GestureDetector`、无手机号/验证码输入框、无 `AuthRemoteDataSource` 方法。 | 移动端无法使用手机验证码登录 |
| **Flutter 退出登录** | 仅客户端清理，未通知服务端 | `lib/features/profile/presentation/pages/profile_page.dart:101,405`：调用 `SessionCleanupService.clearAndRedirectToLogin()` 清空本地存储，**未调用 `/system/auth/logout`**。 | 服务端 Token 未及时吊销，审计日志缺失退出记录 |
| **App 端认证接口** | `AppAuthController` 缺失社交登录且设备信息未落库 | `AppAuthController.java`：无 `/social-auth-redirect`、`/social-login`（尽管 `tenant.ignore-urls` 中已配置 `/app-api/system/auth/social-*`）；`AppAuthLoginReqVO` 接收了 `deviceType`/`deviceId` 但 `AdminAuthServiceImpl.appLogin` 未写入 Token；`logout` 仍存在 `TODO: 按 deviceType/deviceId 精确撤销`。 | 无法实现真正的按端/按设备精细化踢下线与多端会话治理 |
| **微信开放平台** | `WECHAT_OPEN` 未配置 | `SocialTypeEnum.WECHAT_OPEN(32)` 已定义，但 `application*.yaml` 的 `justauth.type` 下未配置 `WECHAT_OPEN`。 | PC 端微信扫码登录不可用 |

---

## 三、P2 级：架构、安全与体验优化项

1. **`SocialLogin.vue` 状态污染与链路不完整**：
   - `SocialLogin.vue` 复用了模块级全局单例 `useLoginState()`，若用户之前在 `LoginForm` 切换过状态（如切到 `MOBILE`），跳转 `/social-login` 后表单可能被 `v-show` 隐藏。
   - `tryLogin()`（第 247-259 行）未校验 `code` 是否存在即发起请求，且 `catch (err) {}` 静默吞掉异常；登录成功后也未像 `LoginForm.vue` 那样预加载 `userStore.setUserInfoAction()` 和 `dictStore.setDictMap()`；`handleLogin` 第 306 行复制了 `/login?redirect=` 字符串替换逻辑，在 `/social-login` 下失效。
2. **第三方登录配置缺少租户级隔离**：
   - `tenant_social_client` 表唯一索引为 `(userType, socialType)`，全平台所有租户共用同一套钉钉/企微 AppKey；对于有独立企业微信/钉钉应用的 SaaS 大客户，无法配置租户专属社交应用。
3. **Web Axios 拦截器与加密细节**：
   - `src/config/axios/service.ts`：请求拦截器白名单使用 `url.indexOf('/login') !== -1`，会误匹配包含 `/login` 的其他路径；`refreshToken()` 直接修改全局 `axios.defaults.headers.common['tenant-id']`；响应拦截器第 212 行存在永远不会执行的死代码 `else if (code === 401)`。
   - `src/utils/auth.ts`：`setLoginForm()` 使用硬编码在 `src/utils/jsencrypt.ts` 中的 RSA 密钥对密码加密并存入 `localStorage`（且原地修改传入的响应式对象 `loginForm.password`）。前端硬编码私钥无法真正防本地泄露，且登录失败时有密文回显风险。
4. **Flutter 冷启动 Token 校验与接口命名统一**：
   - `AuthBootstrapCoordinator` 冷启动仅从 `TokenStorage` 恢复状态，不主动校验 Token 是否已在服务端过期或被踢，依赖首屏 API 返回 401 再刷新（若网络慢或 WS 先连，会有短暂状态抖动）。
   - Web 端调用 `/system/auth/toTenant`（驼峰），Flutter 端调用 `/system/auth/to-tenant`（短横线），分别对应 `AuthController` 和 `AppAuthController`（而 Flutter 其余接口又走 `/admin-api`，仅因后端路由兼容才通，建议统一契约）。
5. **代码细节瑕疵**：
   - `SocialUserDetail.vue` 第 10 行 `<el-descriptions label="用户头像">` 应为 `<el-descriptions-item>`。
   - `/sso` 路由未加入 `src/permission.ts` 白名单（未登录访问 `/sso` 会先跳 `/login?redirect=...`，见第四节专项审计）。

---

## 四、第三方系统对接 OAuth2.0 联合登录（SSO Server）专项审计

| 级别 | 问题分类 | 精确位置 | 现象与根因 |
| :---: | :--- | :--- | :--- |
| **P0** | **多租户拦截与上下文丢失链式 Bug** | `application.yaml:291-334`<br/>`TenantSecurityWebFilter.java:55-97`<br/>`OAuth2GrantServiceImpl.java:49-70`<br/>`OAuth2TokenServiceImpl.java:183-210` | 1. `/admin-api/system/oauth2/token` 与 `/check-token` 未加入 `shengyu.tenant.ignore-urls`，第三方服务端使用 Basic Auth 调用（无 Bearer Token、无 `tenant-id` 请求头）时直接被 `TenantSecurityWebFilter` 拦截返回 `400`。<br/>2. **链式隐蔽 Bug**：即便加入 `ignore-urls`（使 `TenantContextHolder.setIgnore(true)` 且 `tenantId=null`），`OAuth2GrantServiceImpl.grantAuthorizationCodeForAccessToken` 消费 `OAuth2CodeDO` 后**未将 `codeDO.getTenantId()` 写入 `TenantContextHolder`**，导致 `OAuth2TokenServiceImpl` 落库的 Token `tenant_id = null`，随后第三方持该 Token 访问 `/oauth2/user/get` 仍会被多租户拦截。 |
| **P0** | **`state` 缺省校验必败** | `OAuth2GrantServiceImpl.java:61-65`<br/>`OAuth2CodeDO.java:63` | `/authorize` 未传 `state` 时落库为 `null`；`/token` 校验时执行 `state = StrUtil.nullToDefault(state, "")`，随后 `StrUtil.equals("", null)` 返回 `false`，导致不传 `state` 必抛 `OAUTH2_GRANT_STATE_MISMATCH`。 |
| **P0** | **`redirect_uri` 前缀匹配开放重定向** | `PlatformOAuth2ClientServiceImpl.java:146-149` | 校验 `redirectUri` 仅使用 `StrUtils.startWithAny(redirectUri, client.getRedirectUris())`；若注册 `https://example.com`（无尾部 `/`），攻击者可构造 `https://example.com.evil.com` 绕过校验劫持 `code`。 |
| **P1** | **租户端缺失 `OAuth2ClientController`（前端 404）** | `shengyu-ui-admin-vue3/src/views/system/oauth2/client/*`<br/>`shengyu-module-system/.../controller/admin/oauth2/` | 租户端前端存在完整的 OAuth2 客户端管理页面与 API（请求 `/admin-api/system/oauth2-client/*`），但后端 `shengyu-module-system` 无对应 Controller（仅 `shengyu-module-platform` 有 `PlatformOAuth2ClientController`），菜单点击即 404。 |
| **P1** | **未登录访问 `/sso` 跳转后丢失 Query 参数** | `permission.ts:50-57, 87-92, 101`<br/>`LoginForm.vue:268-271` | `permission.ts:101` 拼接 `/login?redirect=${to.fullPath}` 时未做 `encodeURIComponent`，导致 `/sso?client_id=...&redirect_uri=...` 中的 `&` 被解析为 `/login` 的独立参数，`route.query.redirect` 截断丢失后续所有 OAuth2 参数；且 `permission.ts:91` 回跳时未用 `parseURL` 拆分 path 与 query。 |
| **P1** | **`SSOLogin.vue` 自动授权与状态清理缺陷** | `SSOLogin.vue:98-131, 175-186` | `init()` 仅在 URL 携带 `scope` 参数时才执行 `autoApprove` 检查（若 URL 省略 `scope`，则从 `getAuthorize()` 填充默认 scopes 后已错过自动授权判断）；`formData.scopes` 在路由参数变化时未先清空；`formatScope` 仅硬编码 `user.read` / `user.write` demo 文案。 |
| **P1** | **`client_credentials` 模式半成品** | `OAuth2GrantServiceImpl.java:88-91` | `grantClientCredentials()` 直接抛出 `UnsupportedOperationException("暂时不支持 client_credentials 授权模式")`（含 `// TODO`），无法支持第三方服务端无用户态静默接入。 |
| **P2** | **`password` 模式多租户歧义 & 转换器隐患** | `OAuth2GrantServiceImpl.java:73-80`<br/>`OAuth2OpenConvert.java:38, 44`<br/>`OAuth2OpenController.java:238-242`<br/>`ClientForm.vue:10` | 1. `grantPassword` 在 `/token` 忽略租户时无法区分多租户。<br/>2. `OAuth2OpenConvert.convert` 若 `scopes == null` 会抛 NPE，`convert2` 硬编码 `UserTypeEnum.ADMIN`。<br/>3. `OAuth2OpenController.approveOrDeny` 当 `auto_approve=true` 且 `scope` 为空时 `containsAll(emptySet)` 为 `true` 直接空权限放行。<br/>4. `ClientForm.vue:10` `clientId` 表单项误写 `prop="secret"`。 |
