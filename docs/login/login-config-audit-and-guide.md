# 登录体系全量配置调研、优化标注与配置指南

> 本文档全面梳理租户端与平台端涉及 **登录认证、OAuth2.0 联合登录、第三方社交登录、验证码、短信、加密与多租户** 的全部配置项，标注需要优化/修复的问题，并为晦涩配置项提供 **鼠标悬停（`?`）解释说明与示例值**。

---

## 一、OAuth2.0 客户端配置（`platform_oauth2_client` / `ClientForm.vue`）

用于配置接入本系统的第三方应用（如外部门户、BI、子系统）或内部终端（`tenant`、`tenant_im_uniappx`、`default`）。

| 字段名 | 中文名称 | 晦涩点说明（已同步至前端 `?` 悬停提示） | 推荐示例值 | 现状优化标注 |
| :--- | :--- | :--- | :--- | :--- |
| `clientId` | 客户端编号 | 第三方系统对接时的唯一应用标识（类似 AppKey），调用 `/oauth2/authorize` 与 `/oauth2/token` 时必填。 | `erp-portal-prod` | **已修复 Bug**：原 `ClientForm.vue:10` 误写 `prop="secret"` 导致校验错位，已改为 `prop="clientId"`。 |
| `secret` | 客户端密钥 | 第三方服务端调用 `/oauth2/token` 或 `/check-token` 时用于 HTTP Basic Auth 鉴权的密钥（类似 AppSecret），请妥善保管。 | `a1b2c3d4e5f67890...` | **优化建议**：支持前端一键随机生成高强度密钥 & 脱敏展示。 |
| `accessTokenValiditySeconds` | 访问令牌有效期 | 签发的 `access_token` 有效时长（单位：秒）。过期后需使用 `refresh_token` 换取新令牌。 | `1800`（30 分钟） | 默认 `30 * 60 = 1800` 合理。 |
| `refreshTokenValiditySeconds` | 刷新令牌有效期 | 签发的 `refresh_token` 有效时长（单位：秒），用于免密续期 `access_token`。 | `2592000`（30 天） | **Bug 标注**：原代码默认值 `30 * 24 * 60 = 43200` 实际仅为 **12 小时**（漏乘 60），易导致频繁掉线，建议改为 `2592000`（30 天）。 |
| `authorizedGrantTypes` | 授权类型 | 允许该客户端使用的 OAuth2 授权模式：<br/>• `authorization_code`：授权码模式（三方 Web 联合登录最常用）<br/>• `password`：密码模式（仅限受信任内部应用）<br/>• `implicit`：简化模式<br/>• `refresh_token`：允许刷新令牌<br/>• `client_credentials`：客户端模式（**后端暂未实现**） | `authorization_code`、`refresh_token` | **半成品标注**：`client_credentials` 后端直接抛异常，需在文档与字典中提示或后续补齐。 |
| `scopes` | 授权范围 | 第三方应用可申请的权限范围，对应后端 `@ss.hasScope(...)` 校验。常用内置值：`user.read`（读取用户信息）、`user.write`（修改用户信息）。支持回车自定义输入。 | `user.read`、`user.write` | **优化建议**：前端提供常用内置 Scope 快捷选项，而非纯空下拉。 |
| `autoApproveScopes` | 自动授权范围 | 属于此处勾选范围的权限，用户登录后无需手动点击「同意授权」确认页，系统将自动静默授权并回跳。 | `user.read` | **Bug 标注**：后端需修复 `scope` 为空时误判自动通过的问题；前端 `SSOLogin.vue` 需调整在 `getAuthorize()` 后再判断自动授权。 |
| `redirectUris` | 可重定向 URI 地址 | 授权成功后允许跳转回第三方系统的回调地址白名单（支持配置多个，按回车添加）。必须包含完整协议与域名。 | `https://erp.example.com/sso/callback` | **安全标注**：后端当前使用前缀匹配，建议收紧为精确或同 Origin 匹配，防止开放重定向。 |
| `authorities` | 权限（Spring Security） | 预留的客户端级 Spring Security 权限标识（如 `ROLE_CLIENT`），当前 `authorization_code` 模式下可留空。 | `ROLE_CLIENT`（可留空） | **优化建议**：注明「当前默认可留空」，降低配置困惑。 |
| `resourceIds` | 资源 ID | 预留的资源服务器标识（如 `system-api`），用于多微服务资源隔离，当前单体/聚合服务可留空。 | `system-api`（可留空） | 同上，需明确提示可留空。 |
| `additionalInformation` | 附加信息 | 扩展 JSON 元数据，用于向第三方透传自定义配置（如租户映射、业务渠道标识等），必须为合法 JSON 字符串。 | `{"systemCode":"ERP"}` | **优化建议**：提交前增加 JSON 格式校验。 |

---

## 二、第三方社交应用配置（`tenant_social_client` / `SocialClientForm.vue`）

用于配置微信、企业微信、钉钉等第三方扫码/OAuth 登录凭证。

| 字段名 | 中文名称 | 晦涩点说明（已同步至前端 `?` 悬停提示） | 推荐示例值 | 现状优化标注 |
| :--- | :--- | :--- | :--- | :--- |
| `socialType` | 社交平台 | 第三方平台类型：<br/>• `20`：钉钉<br/>• `30`：企业微信<br/>• `31`：微信小程序<br/>• `32`：微信开放平台（PC 扫码，YAML 暂未配）<br/>• `34`：微信公众号 | `20`（钉钉） / `30`（企微） | 同一 `(userType, socialType)` 全局仅允许启用一条，尚未实现租户级隔离。 |
| `userType` | 用户类型 | 区分该社交应用服务于「租户管理端/App（`ADMIN=2`）」还是「平台运营端（`PLATFORM`）」。 | `2`（管理员/租户成员） | 需与回调登录接口前缀匹配。 |
| `clientId` | 客户端编号 | 对应第三方开放平台的应用标识：<br/>• 钉钉：`AppKey`<br/>• 企业微信：`CorpId`（企业 ID）<br/>• 微信：`AppID` | `dingxxxxxxxx` / `wwxxxxxxxx` | 已添加 `?` 提示区分各平台字段名。 |
| `clientSecret` | 客户端密钥 | 对应第三方开放平台的应用密钥（`AppSecret` / `Secret`）。 | `xxxxxxxxxxxxxxxx` | **安全建议**：编辑回显与列表中建议脱敏展示。 |
| `agentId` | 网页应用 ID（`agentId`） | **仅企业微信（`socialType=30`）必填**：企业微信后台「应用管理 -> 自建应用」中的 `AgentId`。 | `1000002` | 已添加 `?` 提示说明获取路径。 |

---

## 三、后端 YAML 核心登录与安全配置（`shengyu-server/src/main/resources/application*.yaml`）

| 配置路径 | 含义与示例 | 现状问题与优化标注 |
| :--- | :--- | :--- |
| `shengyu.tenant.ignore-urls` | 不强制要求 `tenant-id` 请求头的接口白名单（如登录、验证码、OAuth2 换票）。 | **P0 已修复**：原配置遗漏 `/admin-api/system/auth/refresh-token`、`/logout`、`/oauth2/token`、`/oauth2/check-token` 及 `/app-api` 对应接口，导致无 `tenant-id` 时报 400。 |
| `shengyu.security.permit-all-urls` | 免登录白名单。 | **优化标注**：`application.yaml:218` 存在拼写错误的重复键 `permit-all_urls:`（下划线），应清理以免误导。 |
| `shengyu.sms-code.begin-code` / `end-code` | 短信验证码随机生成范围（如 `100000` ~ `999999`）。 | **P0 高危隐患**：基础 `application.yaml:347-348` 写死 `9999` ~ `9999`，生产环境若未覆盖会导致万能验证码漏洞！应改为 `100000`~`999999`，仅在 `local`/`dev` 覆盖为测试码。 |
| `shengyu.captcha.enable` & `aj.captcha.*` | 滑块/点选验证码总开关与 `aj-captcha` 参数（`type: blockPuzzle`、`cache-type: redis`）。 | `local`/`dev` 为 `false`，需与前端 `VITE_APP_CAPTCHA_ENABLE` 保持一致（否则后端校验前端不弹窗或反之）。 |
| `shengyu.api-encrypt.*` | 接口 AES 加解密配置（`enable: true`、`request-key`、`response-key`）。 | **安全标注**：当前 32 位 AES 密钥明文提交在 `application.yaml:226-227`，应迁移至环境变量 `${API_ENCRYPT_REQUEST_KEY:...}`。 |
| `justauth.type.*` | JustAuth 默认配置（`DINGTALK`、`WECHAT_ENTERPRISE`、`WECHAT_MP`、`WECHAT_MINI_PROGRAM`）。 | **优化标注**：明文密钥在 `local`/`dev.yaml` 中应改用环境变量；缺少 `WECHAT_OPEN`（PC 微信扫码）；`SocialClientServiceImpl` 存在反射修改共享对象的线程安全问题。 |
| `shengyu.app-register.*` | App 端邮箱自助创建企业配置（`enabled`、`default-package-id`、`account-count`）。 | 支持环境变量注入，结构较规范。 |

---

## 四、前端与移动端环境配置

| 端侧 | 配置项 | 含义与示例 | 优化标注 |
| :--- | :--- | :--- | :--- |
| **Web (`shengyu-ui-admin-vue3`)** | `VITE_APP_CAPTCHA_ENABLE` | 是否开启登录图形验证码（`'true'` / `'false'`） | `.env` 为 `true`，`.env.front` 为 `false`，需确保与后端 `shengyu.captcha.enable` 同步。 |
| **Web (`shengyu-ui-admin-vue3`)** | `VITE_APP_TENANT_ENABLE` | 是否开启多租户请求头 `tenant-id`（`'true'`） | 建议保留开启，配合登录前 `getTenantByWebsite` 与登录表单租户兜底。 |
| **Web (`shengyu-ui-admin-vue3`)** | `VITE_APP_API_ENCRYPT_ENABLE` | 是否开启请求/响应 AES 加密（`'true'`） | 密钥同样存在于前端环境文件中，仅防抓包明文，不可替代 HTTPS。 |
| **Flutter (`app_config.dart`)** | `authorizationHeaderWhiteList` / `tenantHeaderWhiteList` | 免带 `Authorization` 和 `tenant-id` 的路径前缀白名单 | `tenantHeaderWhiteList` 需与后端 `ignore-urls` 对齐（补充 `/system/auth/refresh-token` 等）。 |
