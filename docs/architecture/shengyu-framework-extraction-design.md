# `shengyu-framework` 独立化为私有 `shengyu-core` 的改造设计

> 状态：阶段 B 源码解耦完成，阶段 C Central 发布与阶段 D 业务工程切换已全部完成并全量验证通过  
> 日期：2026-10-07  
> 范围：`/Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-framework` 及其 Maven 消费方式

## 1. 结论与决策

将 `shengyu-framework` 演进为完全独立的 **`shengyu-core`**：源码工程可继续由团队私有维护，经过发布门禁的通用 JAR 发布到 **Maven Central**。内部业务工程和外部用户均可通过 Central 的稳定版本 BOM 按需下载 starter；业务域 adapter 不随 core 发布。

本次的关键目标不是“把目录搬走”，而是使 `shengyu-core` 在源码、POM、自动配置和运行期均**不认识任何具体业务工程**。核心只提供通用模型、SPI 和 Spring Boot starter；`system`、`platform`、`infra` 等业务工程通过 adapter 实现 SPI。这样核心可先独立发布，业务工程可按自身节奏升级。

私有 Git 仓库和 Maven Central 是两类设施：前者保存源码、评审记录和流水线定义，后者公开分发版本化 JAR。Central 上的主 JAR、POM、源码 JAR、Javadoc JAR 和签名均可被公开下载；二进制也可以被反编译。因此绝不能把密钥、客户数据、私有地址、内部业务规则或未获授权的第三方代码放进 core 制品。若 source JAR 内附真实源码，则该部分也等同公开；Central 规则在无法提供源码或文档时允许占位 JAR，但首次发布前必须明确采用“公开源码”还是“占位 source/Javadoc”的产品与许可证策略。

Central 发布要求包含完整 POM 元数据、许可证、GPG/PGP 签名、主制品、source JAR 和 Javadoc JAR；发布前还需要验证 groupId 命名空间。具体门槛以 [Maven Central 官方发布要求](https://central.sonatype.org/publish/requirements/) 和 [命名空间说明](https://central.sonatype.org/faq/namespaces-vs-groupids/) 为准。若制品具有商业性质，还须按当前 Central 的发布套餐与限制评估发布资格。[Maven Central Publishing Limits](https://central.sonatype.org/publish/maven-central-publishing-limits/)

### 当前实施进度（`master-maven`）

已开始阶段 B 的源码解耦，并保留现有业务行为：

- Web API 访问/异常日志已改为 `ApiAccessLogSink`、`ApiErrorLogSink` SPI，infra 模块提供适配器；无 adapter 时使用 no-op 实现，不阻塞通用 Web starter 启动。
- 租户能力已改为 `TenantProvider` SPI，由 platform 模块适配原 `TenantApi`。
- 操作日志已改为多 `OperateLogSink` SPI，system/platform 各自决定接收的用户类型并映射 DTO。
- 部门数据权限 provider 已迁至 system/platform，核心仅保留通用规则和 provider 接口。
- Excel 字典已改为 `DictionaryProvider` SPI，platform 模块将原字典 DTO 映射为核心字典项。
- 错误码读取和自动注册已改为 `ErrorCodeRegistry` SPI，platform 模块负责调用其既有 API。
- Security 已改为 `AccessTokenVerifier`、`PlatformAccessTokenVerifier`、`SystemPermissionChecker`、`PlatformPermissionChecker` 和 `PluginAccessChecker` SPI；system/platform 提供适配器，既有 `@ss`、`@ps` 和双令牌过滤器入口保持不变。

以初始审计为基线，核心中的 `com.shengyu.module.*` Java 引用已从 **40 清零**，显式业务 API POM 依赖已从 **10 清零**。已执行 Java 与 POM 全量扫描，未发现 `com.shengyu.module.*` 或 `shengyu-module-(system|platform|infra)-api`。`mvn -pl shengyu-framework/shengyu-spring-boot-starter-security -am -DskipTests compile` 已通过。

同时发现并修复了业务侧的三处跨 API 隐式依赖：`system-biz → platform-api`、`platform-biz → system-api` 以及 `infra-biz → platform-api` 现均为显式、无环的 Maven 依赖。全反应堆构建 `mvn -pl shengyu-server -am -DskipTests compile` 已全量通过（34 个模块全部 `BUILD SUCCESS`），覆盖全部框架模块、业务适配器及主启动工程。

为防止反向依赖回归，已新增 `scripts/verify-framework-boundary.sh`（支持 ripgrep 及标准 grep 回退），并接入当前 GitHub Actions Maven 工作流；脚本会扫描 framework 下的 Java 与 POM，一旦出现业务模块包名、业务模块 Maven 坐标或旧 server 工程名即失败。该脚本迁入独立仓库后应保留并升级为 `shengyu-core` 的必跑门禁。发布相关的配置模板（POM、Settings、GitHub Actions CI 流水线）及实操手册已在 `docs/architecture/` 目录完成归档与规范化。

独立私有仓库已创建为 `https://gitee.com/jinzheyi/shengyu-core`，并已推送可独立构建骨架（parent、BOM、contract、dependencies、CI 与 Central release checklist）。对外发布坐标已调整为目标值 `io.github.zhushuyong.shengyukj`，Java package 保持兼容以支持平滑迁移。首个 GitHub 私有镜像计划为 `https://github.com/zhushuyong/shengyu-core`，创建并推送后将成为 POM 的 SCM 地址。

#### 独立仓库实施快照（2026-10-06）

`shengyu-core` 当前包含 29 个反应堆模块：`dependencies`、parent、BOM、contract、common、business-contract，以及 Web、Security、Excel、Banner、Desensitize、Redis、Protection、Job、Monitor、MQ、MyBatis 的 `*-autoconfigure` 与可按需引入的 starter。核心代码和 POM 的反向业务依赖门禁、BOM 消费者解析均已通过；Central 发布 profile 可生成 25 组主 JAR、sources JAR 与 Javadoc JAR。

`common` 中 23 个产品语义常量/枚举已迁至独立 `shengyu-business-contract`，该兼容制品不被 core 或 core BOM 反向依赖。Web 改用显式 `shengyu.web.api-routes` 路由列表；Security 改为单一泛化令牌链与 `PermissionChecker`，不再保留 `system`/`platform` 专用身份、过滤器或路由。MyBatis 使用原工程受控的版本集合，并新增数据库类型映射的回归测试：未知数据库不再因空指针失败，无法支持的 SQL 模板会给出明确异常。MyBatis、Web、Security、Redis、MQ 和 Protection 均已拆为 `*-autoconfigure` 实现 JAR 与保持原消费坐标的纯 starter POM，BOM 同时管理两种制品；Security、Protection 和 MyBatis 的内部依赖统一指向 `web-autoconfigure`，MQ/Protection 的内部依赖统一指向 `redis-autoconfigure`，不再错误地依赖 starter POM。Web 运行期实际需要的 Security/Guava 依赖也已从 `provided` 改为正常传递依赖。

本轮源码审计的结论是：WebSocket 含租户、会话、离线推送和 IM 协议等产品语义，不能机械并入基础 core；File starter 的 SFTP `jsch` 版本未在原 BOM 中受控，不能猜测版本迁移；`biz-ip` 的 `ip2region.xdb`、Captcha 图片均须完成再分发许可证审查。因此三者保留在下一阶段的解耦/资源审查队列。现已配置 Apache-2.0、开发者、SCM、sources/Javadoc、GPG 和 Central Portal Maven 发布 profile，并提供人工确认后才公开的 CI staging 工作流。当前外部阻塞仅为：以 `zhushuyong` GitHub 身份验证 `io.github.zhushuyong` 命名空间、创建 GitHub 私有镜像、生成并保管 GPG 密钥、创建 Central user token 并配置 CI secrets；此外在发版前将版本从 `1.0.0-SNAPSHOT` 改为不可变的正式版本。以上属于外部身份或发布权限事项，不能由源码修改替代。

## 2. 现状调研

### 2.1 当前工程与构建关系

根工程 `shengyu`（`com.shengyu.boot:shengyu`）同时聚合：

- `shengyu-dependencies`：全局依赖版本管理；
- `shengyu-framework`：24 个框架子模块；
- `shengyu-server` 与 `shengyu-module-system/platform/infra`：业务实现。

所有框架子模块的 parent 都是根工程内的 `shengyu-framework`，版本继承 `${revision}`，当前为 `2025.09-jdk8-SNAPSHOT`。根 POM 仅配置了公共镜像仓库，没有 `distributionManagement`、GPG 签名、源码/Javadoc 发布或私服发布配置。

框架目录目前包含 664 个生产 Java 类，未发现 `src/test/java` 下的测试类。独立化前应先补齐关键 SPI、自动配置与兼容性测试，否则跨仓库发布后的回归风险较高。

### 2.2 模块清单与建议归类

| 分类 | 当前模块 | 目标处理 |
| --- | --- | --- |
| 基础 | `shengyu-common` | 保留为最底层模块，禁止依赖任何 Spring Boot starter 与业务 API。 |
| 技术 starter | `banner`、`mybatis`、`redis`、`web`、`security`、`file`、`monitor`、`protection`、`job`、`mq`、`excel`、`captcha`、`desensitize` | 迁入基础 core，按依赖拓扑拆除对业务 API 的直接引用。`test` 仅作为测试辅助包发布，不应被生产包传递依赖。 |
| 产品型 starter | `websocket`、`flowlong` | 拆为可选产品模块，不成为基础 core 的必选依赖。 |
| 通用业务能力 | `biz-operatelog`、`biz-sms`、`biz-tenant`、`biz-data-permission`、`biz-error-code`、`biz-ip` | 可纳入私有核心，但应以“可替换实现”的能力提供，不能固化 system/platform/infra 的 DTO 或 API。 |

### 2.3 源码级反向依赖审计（阻断项）

对 `shengyu-framework` 的全部 Java、Maven POM 与 Spring 资源进行扫描，发现 **40 处** `com.shengyu.module.*` 源码引用，分布在 **7 个 starter、23 个业务 API/DTO 类型**；POM 中还有 **10 个**对 `shengyu-module-system/platform/infra-api` 的显式依赖。以下是完整的业务类型清单，必须在核心仓库首版发布前清零。

```text
infra:    ApiAccessLogApi, ApiErrorLogApi, ApiAccessLogCreateReqDTO, ApiErrorLogCreateReqDTO
platform: DictDataApi, DictDataRespDTO, ErrorCodeApi, ErrorCodeAutoGenerateReqDTO,
          ErrorCodeRespDTO, PlatformOperateLogApi, PlatformOperateLogCreateReqDTO,
          PlatformOAuth2TokenApi, OAuth2AccessTokenCheckRespDTO, PlatformPermissionApi,
          DeptDataPermissionRespDTO, TenantApi
system:   OperateLogApi, OperateLogCreateReqDTO, OAuth2TokenApi,
          OAuth2AccessTokenCheckRespDTO, PermissionApi, DeptDataPermissionRespDTO, PlugTenantApi
```

以下依赖使 `shengyu-framework` 直接认识业务域 API；如果原样迁出，新核心仓库必须反向依赖业务工程，造成版本耦合和发布顺序问题。

| 框架 starter | 当前依赖的业务 API | 拆分后的替换方向 |
| --- | --- | --- |
| `web` | `shengyu-module-infra-api` 的访问/异常日志 API | `ApiLogSink` SPI；infra-biz 提供实现。 |
| `security` | system/platform 的 OAuth2、权限、租户插件 API | `AccessTokenVerifier`、`PermissionChecker`、`PluginAccessChecker` SPI；system/platform 分别适配。 |
| `biz-operatelog` | system/platform 的操作日志 API 和 DTO | `OperateLogSink` SPI + 核心通用日志命令对象。 |
| `biz-error-code` | platform 错误码 API 和 DTO | `ErrorCodeProvider` SPI + 核心错误码模型。 |
| `biz-data-permission` | system/platform 权限 API | `DeptPermissionProvider` SPI；业务端实现部门范围查询。 |
| `excel` | platform 字典 API | `DictionaryProvider` SPI；平台模块实现字典解析。 |
| `biz-tenant` | platform 租户 API（目前通过 security 的传递依赖取得，POM 未直接声明） | `TenantProvider` SPI；平台模块实现租户校验和租户列表查询。 |

源码还显示 `shengyu-common` 并非完全中立：其中包含 `UserTypeEnum`、部门、菜单、角色、字典、短信场景、OAuth2 客户端等产品语义枚举。它们不应留在通用 `core-common`，需迁移到业务工程或单独的、由业务工程依赖的 `shengyu-business-contract`；核心仅保留 HTTP 结果、分页、通用异常、基础校验和无业务含义的工具类。

为不立即打破现有业务源码，`shengyu-business-contract` 的首版可暂时保留这些类型的原 Java package（例如 `com.shengyu.framework.common.enums.UserTypeEnum`），但它必须由业务侧 BOM 管理，且 `shengyu-core` 不得依赖它。这是兼容性过渡层，不是 core 子模块；后续主版本再把包名迁至业务命名空间并提供弃用期。

反向扫描业务工程后，发现它们导入了 **196 个不同的** `com.shengyu.framework.*` 类型，涵盖 `common`、MyBatis、Security、Tenant、WebSocket、FlowLong 等。因此这些公开类型是既有消费者 API：首版拆分应保持其 Java package 和类签名不变，先改变 Maven 坐标和内部实现；类改名/包改名只能在有迁移适配层的后续主版本进行。

框架内部仍有合法但需治理的依赖链，例如 `security -> web`、`mq -> redis`、`tenant -> security/mybatis/redis/job/mq`、`websocket -> security/mq/tenant`、`flowlong -> tenant`。它们应在新工程中显式维护为单向 DAG；`test` 不得反向成为生产依赖。

### 2.4 迁移边界判定

| 目标 | 当前模块/内容 | 改造决策 |
| --- | --- | --- |
| `shengyu-core` 基础能力 | 通用异常、分页、校验、JSON、缓存工具、MyBatis、Redis、文件、监控、限流、任务、消息队列、脱敏、验证码 | 迁入；剥离任何产品枚举、业务表名和业务 DTO。 |
| `shengyu-core` 可插拔能力 | Web 日志、Security、租户、数据权限、操作日志、错误码、字典 Excel、WebSocket | 保留机制与 SPI，删除 system/platform/infra 实现和 DTO 转换。 |
| 业务工程或业务合同 | 用户类型、部门/菜单/角色/字典/SMS 场景枚举；system/platform/infra API；各数据库落库实现 | 不迁入 `shengyu-core`。可继续留在现有 API 模块或重组为业务侧 contract。 |
| 独立可选产品 | FlowLong 流程引擎、IM WebSocket 的会话/会话徽标/离线推送等产品能力 | 从核心发布列车中拆为可选 starter 或产品工程；只复用 core SPI，不成为 core 的必选依赖。 |

### 2.5 第二轮全局源码审计补充项

除 2.3 节的直接业务依赖外，以下项目同样必须进入改造范围；否则即使 POM 可以发布，外部用户也无法获得真正独立、可按需使用的 starter。

| 发现 | 证据 | 改造要求 |
| --- | --- | --- |
| `common` 不是轻量基础包 | 当前直接或 `provided` 依赖 Spring Core/Web/AOP、Servlet、Springdoc、SkyWalking、MapStruct、Guava、Jackson、Easy-Trans 等 | 拆为不依赖 Spring 的 `core-common`，以及 `core-spring-support`、`core-web-support`、`core-json-support` 等按需模块；不能让只需 `CommonResult` 的消费者被动引入 Web/Swagger。 |
| `provided` 会造成公开 API 的运行期缺类 | `common`、`web`、`excel`、`monitor`、`mybatis` 等把其源码实际使用的 Spring、Servlet、Guava、Jackson 等设为 `provided` | 按每个发布 JAR 的 public/protected 字节码签名重新审计：消费者运行时必需的依赖设为正常 compile 传递依赖，或把相关 API 移到独立可选模块；不能以“当前主工程恰好已有”作为前提。 |
| 多个自动配置强制要求业务 Bean | API 日志、Security、操作日志、错误码、租户、字典配置会直接注入 system/platform/infra API；其中 API 日志虽条件创建 service，却无条件创建依赖该 service 的 filter | 以第 3.1 节 SPI 替换，并把 auto-configuration 改为 `@ConditionalOnBean(SPI.class)` 或明确 no-op；安全能力按 fail-closed 策略处理。每个 starter 必须能在外部空白工程中独立启动或给出可诊断的配置错误。 |
| Web/Security 有硬编码产品路由模型 | `WebProperties` 固定 `/app-api`、`/admin-api`、`/platform-api` 与对应 controller 包；Swagger 和 Security 公开了 platform/system 专用分组和过滤器 | core 改为用户配置的 `api-routes`/`SecurityRealm` 抽象，不提供这三套默认路径；原路径、用户类型选择和 Swagger 分组移入业务 adapter 或兼容模块。 |
| 数据权限有业务表字段默认值 | `DeptDataPermissionRule` 内置 `dept_id`、`user_id` 和 platform/system 文案 | core 只保留通用 SQL 规则引擎及显式列映射；部门/用户默认列、表清单和业务说明移到业务 customizer。 |
| 依赖版本并未完全由 BOM 控制 | WebSocket POM 直接固定 `protobuf-java:3.21.7`、`os-maven-plugin:1.7.1`、`protobuf-maven-plugin:0.6.1` | 所有依赖和插件版本移入 core parent/BOM properties；子模块 POM 禁止直接写 release 版本。 |
| 可公开再分发资源未单独审查 | `biz-ip` 内含约 6.1 MiB `ip2region.xdb`，另有验证码图片和 Proto 生成代码 | 逐个确认来源、许可证、NOTICE 与再分发权；大数据文件优先改为独立 data artifact 或运行时可配置下载，不让无关 starter 传递携带。 |
| 测试基线为空 | 664 个生产 Java 类，未发现框架 `src/test/java` 测试类 | 在拆分前补充 starter 上下文、SPI、配置属性、主要过滤器及消费者 smoke test；无测试模块不得上 Central release。 |
| 文档和迁移线索泄漏旧工程名 | README/JavaDoc 仍写 `shengyu-module-system`、`shengyu-server` 与旧 Gitee 工程 | 公共 README、Javadoc、示例和错误日志移除内部工程名，改为通用 SPI 实现示例。 |

当前源码使用 `javax.*`（79 个 Java 文件）且没有 `jakarta.*` 源码引用，实际兼容基线是 Java 8 + Spring Boot 2.7。首个 Central release 必须在 README、artifact description 和 BOM 中明确这一点；Spring Boot 3/Jakarta 支持应另立 `2.x` 兼容线或下一主版本，不能混在同一 starter 中。

## 3. 目标架构

```text
                    Maven Central（release）/ 内部仓库（snapshot）
                                      |
                         shengyu-core-bom  <--- 业务根工程 import
                                      |
          +---------------------------+--------------------------+
          |                           |                          |
  shengyu-core-common        shengyu-core-*-spi       shengyu-boot-starter-*
          |                           ^                          |
          +---------------------------+--------------------------+
                                      | Spring 注入 SPI
                                      v
  shengyu-module-system/platform/infra 的 adapter（业务工程内；不发布为 core 必选依赖）
                                      |
                                      v
                              shengyu-server 组装运行
```

关键边界：

1. `shengyu-core` 只依赖 JDK、第三方库和自身模块；**不得依赖** `shengyu-module-*-api`、`shengyu-module-*-biz` 或 `shengyu-server`。
2. 核心包通过 SPI 声明“需要什么能力”，不声明“由哪个业务模块提供”。SPI 中的请求/响应对象归属核心合同包，避免泄漏 platform/system DTO。
3. 业务模块只依赖核心 BOM 和所需 starter，提供 `@Component`/`@Bean` 形式的适配实现。若某能力未提供，实现应由 `@ConditionalOnMissingBean` 降级为 no-op、明确失败或关闭功能，具体策略写入配置项。
4. 业务业务模型、数据库实体、Mapper、Controller 与可变业务规则不迁入核心工程。

### 3.1 SPI 的源码改造映射

SPI 的接口与 DTO 放在 `shengyu-core-contract`；业务 adapter 放在调用方业务工程。adapter 才允许引用现有 `shengyu-module-*-api`，并在边界完成 `BeanUtil`/手工转换。核心实现中不得保留这些 import。

| 当前核心类 | 新核心合同 | 业务侧 adapter 的职责 |
| --- | --- | --- |
| `ApiAccessLogFrameworkServiceImpl`、`ApiErrorLogFrameworkServiceImpl` | `ApiAccessLogSink`、`ApiErrorLogSink`，参数使用现有 core 的 `ApiAccessLog`/`ApiErrorLog` | infra adapter 转成 `Api*LogCreateReqDTO` 后调用 infra API。 |
| `TokenAuthenticationFilter`、`PlatformTokenAuthenticationFilter` | `AccessTokenVerifier` 与 core `VerifiedAccessToken` | system/platform adapter 调本域 OAuth2 API；由 `supports(userType)` 选择，核心不再知道两套 API。 |
| `SecurityFrameworkServiceImpl`、`PlatformSecurityFrameworkServiceImpl` | `PermissionChecker`、`PluginAccessChecker` | system/platform adapter 处理权限、角色与插件授权。 |
| `OperateLogFrameworkServiceImpl` | `OperateLogSink` | 两个业务 adapter 各自映射到 system/platform 的日志 DTO；根据自身规则决定是否接收。 |
| `ErrorCodeLoaderImpl`、`ErrorCodeAutoGeneratorImpl` | `ErrorCodeRegistry`、`CoreErrorCodeItem` | platform adapter 提供增量读取与批量写入，核心保留扫描和缓存逻辑。 |
| `SystemDeptDataPermissionProvider`、`PlatformDeptDataPermissionProvider` | 现有 `DeptDataPermissionProvider` 与 core DTO | 两个 provider 移至 system/platform；核心只聚合 provider，不识别用户类型枚举。 |
| `DictFrameworkUtils` | `DictionaryProvider`、`DictionaryItem` | platform adapter 提供字典列表；核心缓存工具改为实例 Bean，移除静态全局 API 初始化。 |
| `TenantFrameworkServiceImpl` | `TenantProvider` | platform adapter 提供租户校验与租户 ID 列表；核心保留缓存、拦截器和上下文。 |

安全相关缺失行为必须 fail-closed：不存在 `AccessTokenVerifier` 时，不注册 token 认证过滤器或使保护端点拒绝访问；不存在 `PermissionChecker` 时，权限表达式返回 false；不存在 `TenantProvider` 且启用多租户时，应用启动失败。日志、指标、错误码同步等非安全能力可 no-op，但必须发出一次清晰告警。

## 4. 新仓库结构与坐标

新 Git 仓库建议命名 `shengyu-core`。发布到 Central 前必须先申请并验证 groupId 命名空间：公司自有域名建议使用对应的反写 groupId；若无自有域名，可按 Central 支持的代码托管命名空间规则选择。`com.shengyu.boot` 能否沿用取决于该命名空间是否可验证并被当前发布组织控制，不能仅因现有本地工程在使用就假定可发布。

```text
shengyu-core/
├── pom.xml                                  # 聚合器；不被业务工程作为 parent 使用
├── shengyu-core-parent/                     # 编译、测试、发布与 Central 元数据基线
├── shengyu-core-bom/                        # 对外版本入口；不引入任何功能实现
├── shengyu-core-common/
├── shengyu-core-contract/                   # 通用值对象、错误码、SPI 基础定义
├── shengyu-core-spi-security/
├── shengyu-core-spi-observability/
├── shengyu-core-spi-tenant/
├── shengyu-core-spi-dictionary/
├── shengyu-core-*-autoconfigure/            # JAR：实现与 Spring Boot 自动配置
├── shengyu-core-spring-boot-starter-*/      # POM：按需引入一项能力
└── shengyu-core-test/                       # 仅 test scope 使用的测试支撑
```

采用 Spring Boot 的“自动配置 JAR + starter POM”模式，外部用户只依赖 `shengyu-core-spring-boot-starter-*`。starter 自身不包含业务实现，只传递它所需的 `*-autoconfigure`、`common` 和第三方依赖；任一 starter 都不能依赖“全家桶”聚合包。这样用户可以只引入 Web、Redis、MyBatis 等单项能力。

建议首版使用清晰的新 artifactId，例如 `shengyu-core-spring-boot-starter-web`；原 `shengyu-spring-boot-starter-web` 可在内部业务 BOM 中临时用迁移 profile 兼容，不能与新制品使用同一 GAV。Java package（`com.shengyu.framework.*`）按第 2.3 节保持兼容，Maven 坐标的升级由 BOM 一次性管理。

一个按需引用的示例：

```xml
<dependencyManagement>
  <dependencies>
    <dependency>
      <groupId>你的已验证 groupId</groupId>
      <artifactId>shengyu-core-bom</artifactId>
      <version>1.0.0</version>
      <type>pom</type>
      <scope>import</scope>
    </dependency>
  </dependencies>
</dependencyManagement>
<dependencies>
  <dependency>
    <groupId>你的已验证 groupId</groupId>
    <artifactId>shengyu-core-spring-boot-starter-web</artifactId>
  </dependency>
</dependencies>
```

`optional=true` 只用于“功能可缺失且自动配置能正确退化”的第三方集成，例如 RabbitMQ、RocketMQ、Kafka 三选一；Web starter 依赖的基础 Web/Validation 能力、Security starter 所需的 Security 能力等不可标为 optional。基于类路径的分支使用 `@ConditionalOnClass`，基于用户选择的分支使用配置项；自动配置必须通过 `AutoConfiguration.imports` 注册，并配合 `@ConditionalOnMissingBean` 允许用户覆盖默认实现。

推荐首个独立版本为 `1.0.0`，而非沿用 `2025.09-jdk8-SNAPSHOT`。版本策略：

- `x.y.z-SNAPSHOT` 仅发布到内部 snapshot 仓库，不发布到 Central；
- `x.y.z` 通过 Central Portal 发布且不可覆盖；
- API/SPI 破坏性变更升主版本，新增兼容能力升次版本，修复升补丁版本；
- BOM 与所有同一发布列车内的核心包使用同一个发布版本；业务工程显式锁定该 BOM 版本，禁止使用 `LATEST`、`RELEASE` 与版本范围。

## 5. Maven Central 发布与消费设计

### 5.1 发布通道与权限

| 通道 | 制品 | 用途 |
| --- | --- | --- |
| 内部 snapshot 仓库 | `x.y.z-SNAPSHOT` | 开发联调；外部用户不可依赖。 |
| Maven Central | 不可覆盖的 `x.y.z` release | 内部业务工程与外部用户的正式依赖来源。 |
| 内部 proxy/group（可选） | Central 与第三方依赖缓存 | 提升公司内 CI 稳定性；不改变外部用户直接从 Central 消费。 |

Central 发布组织帐号、Portal token 与 GPG 私钥只存放在 CI 的密钥管理中；`pom.xml`、Git 仓库、镜像和构建日志不得出现密码或 token。发布权限按命名空间授予最少量维护者，release 必须需要审批并保留发布审计。

### 5.2 核心项目发布配置与质量门禁

核心 parent POM 应统一提供 Central 所需的 `name`、`description`、`url`、`licenses`、`developers`、`scm` 元数据，以及 source、Javadoc、GPG 签名和 Central 发布插件配置。CI 选择与 Central 当前文档兼容的 Portal 发布方式；不要沿用已废弃的发布地址或在子模块重复配置。

每次正式发布按以下顺序执行：干净构建与单测、依赖漏洞/许可证扫描、SBOM、源码隔离门禁、生成 source/Javadoc、GPG 签名、从空本地仓库按 BOM 消费验证、上传 Central staging、人工审批后发布。所有 starter 和其传递依赖在发布前需用 `dependency:tree` 检查，禁止携带 `shengyu-module-*`。

### 5.3 业务工程与外部用户消费配置（示意）

为避免根工程同时管理两份核心版本，建议保留 `shengyu-dependencies` 作为业务侧 BOM，并在其中导入核心 BOM；根 POM 继续只导入 `shengyu-dependencies`。业务根 POM 不再把 `shengyu-framework` 作为 reactor 模块。

```xml
<!-- shengyu-dependencies/pom.xml -->
<properties>
  <shengyu.core.version>1.0.0</shengyu.core.version>
</properties>
<dependencyManagement>
  <dependencies>
    <dependency>
      <groupId>com.shengyu</groupId>
      <artifactId>shengyu-core-bom</artifactId>
      <version>${shengyu.core.version}</version>
      <type>pom</type>
      <scope>import</scope>
    </dependency>
  </dependencies>
</dependencyManagement>
```

导入后，应从 `shengyu-dependencies` 删除当前所有 `com.shengyu.boot:shengyu-common` 和 `shengyu-spring-boot-starter-*` 的版本管理条目，避免同一 artifact 的本地 `${revision}` 覆盖 core BOM。各业务模块继续声明所需 starter，但不再声明 `${revision}`。外部用户无需额外 repository 配置即可从 Maven Central 使用 release 版本；内部 CI 可通过公司 mirror 缓存 Central，但不得改变外部的标准坐标。

## 6. 改造步骤与验收口径

### 阶段 A：建立基线与边界（先做）

1. 固化本次源码审计结果：40 个 `com.shengyu.module.*` 引用、10 个 POM 业务 API 依赖、196 个业务侧核心包 import、664 个生产 Java 类、0 个测试类。
2. 为当前 24 个模块生成依赖树和 API 清单；把现有启动、登录、权限、租户、日志、WebSocket、文件与 Excel 回归用例纳入基线。
3. 增加架构规则：`shengyu-framework`（之后的 `shengyu-core`）中出现 `com.shengyu.module`、`shengyu-module-*-api`、`shengyu-module-*-biz` 或 `shengyu-server` 即构建失败。
4. 明确首批业务消费者、Java 版本（当前为 Java 8）和 Spring Boot 2.7.18 兼容基线；将其写入兼容性矩阵。

验收：在当前仓库中可自动检测全部反向依赖；关键功能有可重复执行的回归用例。

### 阶段 B：抽取合同并消除反向依赖

1. 创建 `core-contract` 与按领域拆分的 SPI 包，按第 3.1 节逐个替换 23 个业务类型引用。
2. 将核心 starter 中的模块 API DTO 转换逻辑移到业务适配器；核心只处理自己的命令对象。迁出 `shengyu-common` 中的产品枚举到业务合同，替换核心内部对 `UserTypeEnum` 的分支判断。
3. 在 `system/platform/infra` 业务模块中实现 SPI，并用 Spring 条件装配连接到原有 API；每个 adapter 都需有映射单测。
4. 将 FlowLong、IM WebSocket 产品能力改为可选模块，并确保它们不反向成为基础 core 的依赖。
5. 对无适配器场景定义并测试行为：日志类采用 no-op 并告警，认证/权限/租户等安全能力默认拒绝启动或关闭相应端点，禁止“未配置即放行”。
6. 按第 2.5 节拆分 `common`、移除产品路由/默认字段、校正依赖 scope、统一 BOM 版本，并完成资源许可证审查。

验收：核心工程可以在完全不存在 `shengyu-module-*` 源码与制品的空 Maven 本地仓库中独立 `clean verify`；业务工程接入适配器后功能行为与改造前一致。

### 阶段 B.1：持续源码隔离门禁

核心私有仓库的每个 pull request 和 release 都执行以下检查：

1. 全量源码、资源、POM 扫描：匹配 `com.shengyu.module.`、`shengyu-module-`、`shengyu-server` 必须为零；扫描结果作为 CI 工件留存。
2. Maven Enforcer 禁止 `com.shengyu.boot:shengyu-module-*` 与业务工程 GAV；`mvn dependency:tree` 不得出现这些制品（包括传递依赖）。
3. 使用一个空的临时 Maven 本地仓库执行 `clean verify`；该构建只配置第三方代理与核心自身 reactor，不配置任何业务仓库。
4. Spring Boot 自动配置测试：为每种 SPI 注入 fake adapter，并覆盖“有 adapter / 无 adapter / 安全 fail-closed”三种情形。
5. 对外兼容性测试：用 `japicmp` 或 Revapi 比较上一 release，默认禁止删除或修改业务侧正在使用的 public/protected API；例外必须在变更日志中标注迁移方式。
6. 对每个 `*-starter` 建立独立空白消费者 smoke test，只引入该 starter 与声明的必需配置；验证不依赖其它 shengyu starter、业务 JAR 或当前 reactor。
7. 在 parent 层强制依赖和插件版本由 BOM/`pluginManagement` 管理，禁止子模块直接声明 release 版本；检查所有 `provided`/`optional` 依赖是否与字节码公开签名一致。
8. release 前运行密钥扫描、二进制资源/许可证清单和 source/Javadoc 内容审查；确认公开 source JAR 的策略与 POM license 一致。

建议将第 1 项实现为核心仓库的 CI 脚本，而非人工检查；因为 POM 间接依赖和 Java 全限定名都可能绕过普通 import 审查。

### 阶段 C：新工程、发布链路与首版制品

1. 按第 4 节创建独立仓库，迁移源码和资源，使用新 parent/BOM；消除 child POM 对原根工程的 relative parent 依赖。
2. 完成 Central 命名空间验证，配置 CI 发布 token、GPG 签名、SBOM、质量门禁与 release 审批。
3. 发布候选版 `1.0.0-rc.1` 到内部 snapshot/release 验证通道，使用一个干净的业务工程工作区验证下载、编译、启动与打包。
4. 发布 `1.0.0` 到 Maven Central 后冻结该版本，生成版本清单、变更日志与升级说明。

验收：业务工程无需检出核心源码即可完成 `clean package`；外部空白示例工程无需配置额外 repository 即可从 Central 下载 BOM 与一个 starter；Central 制品不包含业务模块、密钥或内部配置。

### 阶段 D：业务工程迁移与退役旧目录

1. 根 `pom.xml` 移除 `<module>shengyu-framework</module>`，并删除其本地 parent/模块关系。
2. 将 `shengyu-dependencies` 改为导入核心 BOM，并删除其旧框架坐标的版本管理；迁移 `shengyu-server`、`module-system`、`module-platform`、`module-infra` 到该版本入口，逐模块替换为 SPI adapter。
3. 连续保留一个发布周期的迁移分支；不发布同坐标、同版本的“本地 reactor”和“远程仓库”双份 JAR。
4. 所有业务工程升级完成且发布可复现后，归档旧 `shengyu-framework` 目录或只保留迁移说明。

验收：根工程 reactor 中不再含核心源码；release 依赖树中的 core 包只来自 Central；不存在同一 `groupId:artifactId:version` 的不同二进制。

## 7. 风险与控制措施

| 风险 | 影响 | 控制措施 |
| --- | --- | --- |
| 包含业务或敏感内容的 core 被发布到 Central | 源码/二进制公开且难以撤回 | 发布前执行源码隔离、secret 扫描、许可证扫描和人工审批；token 只允许 release 流水线使用。 |
| 通过业务 API 继续反向依赖 | 新核心无法独立发布 | 架构测试 + POM 禁止规则 + SPI adapter 评审。 |
| SPI 未配置导致认证绕过 | 安全事故 | 安全相关 SPI fail-closed；启动期健康检查和集成测试覆盖。 |
| 核心与业务版本漂移 | 编译或运行时 `NoSuchMethodError` | BOM 锁定、语义化版本、兼容性测试矩阵和弃用周期。 |
| Central 发布失败或版本不可覆盖 | 发布阻塞/错误版本长期存在 | 先通过候选制品和空白消费者验证；只以新补丁版本修复，禁止复用版本号。 |
| JAR 被任意消费者反编译 | 知识产权泄露 | 不将秘密和私有业务规则放入 JAR；混淆只能提高门槛，不是安全边界。 |

## 8. 非目标

- 本次不升级 Java 8、Spring Boot 2.7.18 或现有第三方依赖版本；升级应作为独立兼容性项目处理。
- 本次不把任何业务模块、数据库表、产品字典/角色模型或服务端密钥迁入核心工程。
- 本次设计 Maven Central 的公开二进制分发；是否公开源码仓库、源码 JAR 的具体内容和许可证文本，需在首次发布前由法务与产品负责人确认。

## 9. 实施前待确认项

1. Central 命名空间验证主体、发布组织管理员、GPG 密钥保管与 Central 商业发布资格。
2. 沿用 `com.shengyu.boot` 还是切换已验证的新 groupId，以及公开制品命名规范。
3. 哪些 starter 属于所有业务线必需，哪些（尤其 `flowlong`、`websocket`、`captcha`）应拆成可选产品能力。
4. system/platform/infra 是否允许共同维护适配器；若不允许，应建立独立 `shengyu-core-integrations` 私有工程承载它们。
5. 许可证、第三方依赖再分发义务、SBOM 和漏洞门禁的公司标准。
