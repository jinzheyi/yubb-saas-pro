# `shengyu-core` 发布 Maven Central 操作手册与配置指南

本文档作为 `shengyu-framework` 独立为 `shengyu-core` 并发布至 **Maven Central（Maven 中央仓库）** 的实操指南与配置规范。

---

## 1. 发布总体信息

| 配置项 | 目标规范 | 说明 |
| :--- | :--- | :--- |
| **目标 GroupId** | `io.github.jinzheyi` | 已在 Sonatype Central Portal 成功验证通过（Verified）的命名空间 |
| **独立工程名** | `shengyu-core` | 独立代码仓库（原 `shengyu-framework`） |
| **发布服务平台** | [Sonatype Central Portal](https://central.sonatype.com/) | 2024年起官方采用的新一代发布平台（旧 OSSRH 已停用新用户注册） |
| **发布插件** | `central-publishing-maven-plugin:0.7.0` | Sonatype 官方推荐发布插件 |
| **JDK 基准** | JDK 8 (Java 1.8) | 兼容企业级运行时 |
| **首个正式版本** | `1.0.0` | 生产发布禁止使用 SNAPSHOT 或可变版本号 |

---

## 2. 前置准备事项（外部凭据与资质）

### 2.1 申请与验证 Central Portal 命名空间（Namespace）
1. 访问 [Central Portal](https://central.sonatype.com/) 并注册/登录账号。
2. 进入 **Namespace** 管理页面，点击 **Add Namespace**。
3. 输入申请的命名空间：`io.github.zhushuyong`。
4. 按页面提示完成验证：
   - 系统会生成一个临时验证 Key（例如 `verification-code-xyz123`）。
   - 在 GitHub 账号 `zhushuyong` 下创建一个名为该 Key 的公开临时空仓库，或在个人资料中放置。
   - 点击 **Verify**，通过后该 Namespace 状态变为 **Verified**。

### 2.2 生成并分发 GPG 签名密钥
Maven Central 强制要求所有发布的构件（JAR、POM、javadoc、sources）必须具备 ASCII 装甲的 GPG 签名（`.asc` 文件）。

1. **生成密钥**：
   ```bash
   gpg --gen-key
   # 根据提示输入姓名（如 Zhu Shuyong）、邮箱（如 jin_zheyicn@qq.com）以及 Passphrase（私钥密码）
   ```
2. **查询密钥 ID**：
   ```bash
   gpg --list-keys --keyid-format LONG
   # 输出示例：
   # pub   rsa3072/8A7B6C5D4E3F2A10 2026-10-11 [SC]
   # 其中的 8A7B6C5D4E3F2A10 即为 Key ID
   ```
3. **上传公钥至公共公钥服务器**（Maven Central 会实时校验）：
   ```bash
   gpg --keyserver keyserver.ubuntu.com --send-keys 8A7B6C5D4E3F2A10
   gpg --keyserver keys.openpgp.org --send-keys 8A7B6C5D4E3F2A10
   ```
4. **导出私钥供 CI 流水线使用**：
   ```bash
   gpg --armor --export-secret-keys 8A7B6C5D4E3F2A10 > gpg-secret-key.asc
   ```

### 2.3 生成 Central Portal 发布 Token
1. 登录 [Central Portal](https://central.sonatype.com/)。
2. 点击右上角个人头像 -> **View Account** -> **Generate User Token**。
3. 保存生成的 **Username** 和 **Password/Token**。

---

## 3. 发布相关配置模板

工程内已沉淀三套标准配置模板：
- POM 元数据与插件片段：[`pom-central-publishing-snippet.xml`](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/docs/architecture/templates/pom-central-publishing-snippet.xml)
- Maven 凭据 Settings 模板：[`settings-central-portal.xml`](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/docs/architecture/templates/settings-central-portal.xml)
- CI 自动化流水线模板：[`github-workflow-central-publish.yml`](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/docs/architecture/templates/github-workflow-central-publish.yml)

### 3.1 本地测试构建（Dry-Run）
在正式执行 `deploy` 之前，可在本地验证 Javadoc、Sources 以及 GPG 签名是否能正常生成且无报错：

```bash
mvn clean verify \
  -Pcentral-release \
  -DskipTests=true \
  -Dgpg.passphrase="你的GPG密码"
```

检查 `target/` 目录下是否包含以下文件：
- `xxx-1.0.0.jar`
- `xxx-1.0.0.pom`
- `xxx-1.0.0-sources.jar`
- `xxx-1.0.0-javadoc.jar`
- 各文件对应的 `.asc` 签名文件

### 3.2 执行发布部署
配置环境变量后执行：
```bash
export CENTRAL_PORTAL_TOKEN_USERNAME="你的Token用户名"
export CENTRAL_PORTAL_TOKEN_PASSWORD="你的Token密码"
export GPG_PASSPHRASE="你的GPG密钥密码"

mvn clean deploy \
  -Pcentral-release \
  --settings docs/architecture/templates/settings-central-portal.xml \
  -DskipTests=true
```

发布成功后，可进入 [Central Portal Deployments](https://central.sonatype.com/publishing/deployments) 查看上传批次状态：
- 若 `autoPublish=true`，构件通过规则检验后将自动同步至中央仓库（通常 15~30 分钟内生效）；
- 若设置手动发布，可在 Portal 网页端核对后点击 **Publish**。

---

## 4. 业务工程消费切换对照表（阶段 D）

当 `shengyu-core` 独立并在 Central 发布 `1.0.0` 版本后，业务主工程的依赖管理将做如下切换：

### 4.1 BOM 引入切换
在 `shengyu-dependencies/pom.xml` 中引入 Central BOM：
```xml
<properties>
    <shengyu.core.version>1.0.0</shengyu.core.version>
</properties>

<dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>io.github.jinzheyi</groupId>
            <artifactId>shengyu-core-bom</artifactId>
            <version>${shengyu.core.version}</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>
```

### 4.2 模块坐标升级映射表

| 功能组件 | 原主工程 Reactor 坐标 (老) | Central 独立发布坐标 (新) |
| :--- | :--- | :--- |
| **BOM 管理** | `com.shengyu.boot:shengyu-dependencies` (内部) | `io.github.jinzheyi:shengyu-core-bom:1.0.0` |
| **通用工具** | `com.shengyu.boot:shengyu-common` | `io.github.jinzheyi:shengyu-core-common` |
| **Web 核心** | `com.shengyu.boot:shengyu-spring-boot-starter-web` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-web` |
| **安全权限** | `com.shengyu.boot:shengyu-spring-boot-starter-security` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-security` |
| **MyBatis-Plus** | `com.shengyu.boot:shengyu-spring-boot-starter-mybatis` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-mybatis` |
| **Redis 缓存** | `com.shengyu.boot:shengyu-spring-boot-starter-redis` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-redis` |
| **多租户框架** | `com.shengyu.boot:shengyu-spring-boot-starter-biz-tenant` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-biz-tenant` |
| **操作日志** | `com.shengyu.boot:shengyu-spring-boot-starter-biz-operatelog` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-biz-operatelog` |
| **数据权限** | `com.shengyu.boot:shengyu-spring-boot-starter-biz-data-permission` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-biz-data-permission` |
| **错误码中心** | `com.shengyu.boot:shengyu-spring-boot-starter-biz-error-code` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-biz-error-code` |
| **Excel 导出** | `com.shengyu.boot:shengyu-spring-boot-starter-excel` | `io.github.jinzheyi:shengyu-core-spring-boot-starter-excel` |

---

## 5. 常见发布问题与避坑指南

1. **Javadoc 生成失败（doclint 严格语法报错）**：
   - Java 8 默认开启了严格的 HTML/Tag 校验。在 `maven-javadoc-plugin` 的 configuration 中必须显式配置 `<doclint>none</doclint>` 和 `<failOnError>false</failOnError>`。
2. **GPG 密钥未分发至公共服务器导致验证失败**：
   - Central Portal 验证构件签名时会请求 `keyserver.ubuntu.com` 等节点。密钥生成后需等待 5-10 分钟同步时间。
3. **缺少 Sources JAR 或 Javadoc JAR**：
   - Central Portal 强制要求每个可执行 JAR 模块都必须附带 `sources.jar` 和 `javadoc.jar`（POM 打包类型模块除外）。
4. **禁止 SNAPSHOT 版本发布到 Central**：
   - 发布至 Central 的版本号必须为正式固定版本（如 `1.0.0`），且一旦发布成功无法修改或覆盖。
