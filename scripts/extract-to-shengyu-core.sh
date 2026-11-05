#!/usr/bin/env bash

# ==============================================================================
# extract-to-shengyu-core.sh
# 自动化将 shengyu-framework 核心框架包抽取并组装为独立的 shengyu-core 发布工程
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SOURCE_FRAMEWORK_DIR="${SOURCE_PROJECT_ROOT}/shengyu-framework"

TARGET_DIR="${1:-${SOURCE_PROJECT_ROOT}/../shengyu-core}"
mkdir -p "$(dirname "${TARGET_DIR}")"
TARGET_DIR="$(cd "$(dirname "${TARGET_DIR}")" && pwd)/$(basename "${TARGET_DIR}")"

GROUP_ID="io.github.jinzheyi"
VERSION="1.0.0"

echo "=========================================================="
echo "开始抽取 shengyu-core 独立工程"
echo "源框架路径: ${SOURCE_FRAMEWORK_DIR}"
echo "目标路径:   ${TARGET_DIR}"
echo "发布坐标:   GroupId=${GROUP_ID}, Version=${VERSION}"
echo "=========================================================="

# 1. 前置检查：验证源码边界（禁止含业务依赖）
echo "1. 执行源码反向业务依赖门禁检查..."
bash "${SCRIPT_DIR}/verify-framework-boundary.sh"

# 2. 初始化目标目录结构
echo "2. 创建独立工程目录结构..."
mkdir -p "${TARGET_DIR}/shengyu-core-bom"
mkdir -p "${TARGET_DIR}/.github/workflows"
mkdir -p "${TARGET_DIR}/scripts"

# 3. 复制核心框架模块
echo "3. 复制已解耦的核心子模块..."
CORE_MODULES=(
    "shengyu-common"
    "shengyu-spring-boot-starter-banner"
    "shengyu-spring-boot-starter-web"
    "shengyu-spring-boot-starter-mybatis"
    "shengyu-spring-boot-starter-redis"
    "shengyu-spring-boot-starter-security"
    "shengyu-spring-boot-starter-test"
    "shengyu-spring-boot-starter-monitor"
    "shengyu-spring-boot-starter-protection"
    "shengyu-spring-boot-starter-job"
    "shengyu-spring-boot-starter-mq"
    "shengyu-spring-boot-starter-excel"
    "shengyu-spring-boot-starter-desensitize"
    "shengyu-spring-boot-starter-biz-operatelog"
    "shengyu-spring-boot-starter-biz-sms"
    "shengyu-spring-boot-starter-biz-tenant"
    "shengyu-spring-boot-starter-biz-data-permission"
    "shengyu-spring-boot-starter-biz-error-code"
    "shengyu-spring-boot-starter-biz-ip"
    "shengyu-spring-boot-starter-captcha"
    "shengyu-spring-boot-starter-file"
    "shengyu-spring-boot-starter-flowlong"
    "shengyu-spring-boot-starter-websocket"
)

for mod in "${CORE_MODULES[@]}"; do
    if [ -d "${SOURCE_FRAMEWORK_DIR}/${mod}" ]; then
        echo "  - 复制模块: ${mod} -> ${TARGET_DIR}/${mod}"
        rm -rf "${TARGET_DIR}/${mod}"
        cp -R "${SOURCE_FRAMEWORK_DIR}/${mod}" "${TARGET_DIR}/${mod}"
        # 清理 target 构建目录
        rm -rf "${TARGET_DIR}/${mod}/target"
    else
        echo "  [警告] 模块 ${mod} 不存在，跳过"
    fi
done

# 3.1 复制并组装核心依赖管理模块 shengyu-core-dependencies
echo "3.1 复制并组装 shengyu-core-dependencies..."
rm -rf "${TARGET_DIR}/shengyu-core-dependencies"
cp -R "${SOURCE_PROJECT_ROOT}/shengyu-dependencies" "${TARGET_DIR}/shengyu-core-dependencies"
rm -rf "${TARGET_DIR}/shengyu-core-dependencies/target"
sed -i '' 's|<groupId>com.shengyu.boot</groupId>|<groupId>io.github.jinzheyi</groupId>|g' "${TARGET_DIR}/shengyu-core-dependencies/pom.xml"
sed -i '' 's|<artifactId>shengyu-dependencies</artifactId>|<artifactId>shengyu-core-dependencies</artifactId>|g' "${TARGET_DIR}/shengyu-core-dependencies/pom.xml"
sed -i '' 's|<version>\${revision}</version>|<version>1.0.0</version>|g' "${TARGET_DIR}/shengyu-core-dependencies/pom.xml"

# 4. 复制门禁脚本与发布模板
echo "4. 复制边界校验脚本与 CI 发布工作流..."
cp "${SCRIPT_DIR}/verify-framework-boundary.sh" "${TARGET_DIR}/scripts/"
chmod +x "${TARGET_DIR}/scripts/verify-framework-boundary.sh"

if [ -f "${SOURCE_PROJECT_ROOT}/docs/architecture/templates/github-workflow-central-publish.yml" ]; then
    cp "${SOURCE_PROJECT_ROOT}/docs/architecture/templates/github-workflow-central-publish.yml" "${TARGET_DIR}/.github/workflows/central-publish.yml"
fi
if [ -f "${SOURCE_PROJECT_ROOT}/docs/architecture/templates/settings-central-portal.xml" ]; then
    cp "${SOURCE_PROJECT_ROOT}/docs/architecture/templates/settings-central-portal.xml" "${TARGET_DIR}/settings-central.xml"
fi

# 5. 生成目标工程的根 pom.xml (包含 Central Portal 发布配置)
echo "5. 生成独立工程根 pom.xml..."
cat << 'EOF' > "${TARGET_DIR}/pom.xml"
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <groupId>io.github.jinzheyi</groupId>
    <artifactId>shengyu-core</artifactId>
    <version>1.0.0</version>
    <packaging>pom</packaging>

    <name>${project.artifactId}</name>
    <description>圣钰 SaaS 核心基础框架组件库</description>
    <url>https://github.com/jinzheyi/shengyu-core</url>

    <modules>
        <module>shengyu-core-dependencies</module>
        <module>shengyu-core-bom</module>
        <module>shengyu-common</module>
        <module>shengyu-spring-boot-starter-banner</module>
        <module>shengyu-spring-boot-starter-web</module>
        <module>shengyu-spring-boot-starter-mybatis</module>
        <module>shengyu-spring-boot-starter-redis</module>
        <module>shengyu-spring-boot-starter-security</module>
        <module>shengyu-spring-boot-starter-test</module>
        <module>shengyu-spring-boot-starter-monitor</module>
        <module>shengyu-spring-boot-starter-protection</module>
        <module>shengyu-spring-boot-starter-job</module>
        <module>shengyu-spring-boot-starter-mq</module>
        <module>shengyu-spring-boot-starter-excel</module>
        <module>shengyu-spring-boot-starter-desensitize</module>
        <module>shengyu-spring-boot-starter-biz-operatelog</module>
        <module>shengyu-spring-boot-starter-biz-sms</module>
        <module>shengyu-spring-boot-starter-biz-tenant</module>
        <module>shengyu-spring-boot-starter-biz-data-permission</module>
        <module>shengyu-spring-boot-starter-biz-error-code</module>
        <module>shengyu-spring-boot-starter-biz-ip</module>
        <module>shengyu-spring-boot-starter-captcha</module>
        <module>shengyu-spring-boot-starter-file</module>
        <module>shengyu-spring-boot-starter-flowlong</module>
        <module>shengyu-spring-boot-starter-websocket</module>
    </modules>

    <licenses>
        <license>
            <name>The Apache Software License, Version 2.0</name>
            <url>https://www.apache.org/licenses/LICENSE-2.0.txt</url>
            <distribution>repo</distribution>
        </license>
    </licenses>

    <developers>
        <developer>
            <id>jinzheyi</id>
            <name>Jin Zheyi</name>
            <email>jin_zheyicn@qq.com</email>
            <roles>
                <role>Project Manager</role>
                <role>Architect</role>
            </roles>
            <timezone>+8</timezone>
        </developer>
    </developers>

    <scm>
        <connection>scm:git:git://github.com/jinzheyi/shengyu-core.git</connection>
        <developerConnection>scm:git:ssh://github.com:jinzheyi/shengyu-core.git</developerConnection>
        <url>https://github.com/jinzheyi/shengyu-core</url>
        <tag>HEAD</tag>
    </scm>

    <issueManagement>
        <system>GitHub Issues</system>
        <url>https://github.com/jinzheyi/shengyu-core/issues</url>
    </issueManagement>

    <properties>
        <java.version>1.8</java.version>
        <maven.compiler.source>${java.version}</maven.compiler.source>
        <maven.compiler.target>${java.version}</maven.compiler.target>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
        <spring.boot.version>2.7.18</spring.boot.version>
        <lombok.version>1.18.42</lombok.version>
        <mapstruct.version>1.6.3</mapstruct.version>
        <flatten-maven-plugin.version>1.5.0</flatten-maven-plugin.version>
        <maven-source-plugin.version>3.2.1</maven-source-plugin.version>
        <maven-javadoc-plugin.version>3.6.3</maven-javadoc-plugin.version>
        <sign-maven-plugin.version>1.1.0</sign-maven-plugin.version>
        <central-publishing-maven-plugin.version>0.11.0</central-publishing-maven-plugin.version>
    </properties>

    <dependencyManagement>
        <dependencies>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-core-dependencies</artifactId>
                <version>${project.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-core-bom</artifactId>
                <version>${project.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
        </dependencies>
    </dependencyManagement>

    <build>
        <pluginManagement>
            <plugins>
                <plugin>
                    <groupId>org.apache.maven.plugins</groupId>
                    <artifactId>maven-compiler-plugin</artifactId>
                    <version>3.8.1</version>
                    <configuration>
                        <source>${java.version}</source>
                        <target>${java.version}</target>
                        <annotationProcessorPaths>
                            <path>
                                <groupId>org.springframework.boot</groupId>
                                <artifactId>spring-boot-configuration-processor</artifactId>
                                <version>${spring.boot.version}</version>
                            </path>
                            <path>
                                <groupId>org.projectlombok</groupId>
                                <artifactId>lombok</artifactId>
                                <version>${lombok.version}</version>
                            </path>
                            <path>
                                <groupId>org.mapstruct</groupId>
                                <artifactId>mapstruct-processor</artifactId>
                                <version>${mapstruct.version}</version>
                            </path>
                        </annotationProcessorPaths>
                    </configuration>
                </plugin>
                <plugin>
                    <groupId>org.codehaus.mojo</groupId>
                    <artifactId>flatten-maven-plugin</artifactId>
                    <version>${flatten-maven-plugin.version}</version>
                </plugin>
                <plugin>
                    <groupId>org.apache.maven.plugins</groupId>
                    <artifactId>maven-source-plugin</artifactId>
                    <version>${maven-source-plugin.version}</version>
                </plugin>
                <plugin>
                    <groupId>org.apache.maven.plugins</groupId>
                    <artifactId>maven-javadoc-plugin</artifactId>
                    <version>${maven-javadoc-plugin.version}</version>
                    <configuration>
                        <show>protected</show>
                        <charset>UTF-8</charset>
                        <encoding>UTF-8</encoding>
                        <docencoding>UTF-8</docencoding>
                        <doclint>none</doclint>
                        <failOnError>false</failOnError>
                        <additionalJvmArgs>-Xdoclint:none</additionalJvmArgs>
                    </configuration>
                </plugin>
                <plugin>
                    <groupId>org.apache.maven.plugins</groupId>
                    <artifactId>maven-deploy-plugin</artifactId>
                    <version>3.1.2</version>
                    <configuration>
                        <skip>true</skip>
                    </configuration>
                </plugin>
            </plugins>
        </pluginManagement>
    </build>

    <profiles>
        <profile>
            <id>central-release</id>
            <build>
                <plugins>
                    <plugin>
                        <groupId>org.apache.maven.plugins</groupId>
                        <artifactId>maven-source-plugin</artifactId>
                        <version>${maven-source-plugin.version}</version>
                        <executions>
                            <execution>
                                <id>attach-sources</id>
                                <phase>package</phase>
                                <goals>
                                    <goal>jar-no-fork</goal>
                                </goals>
                            </execution>
                        </executions>
                    </plugin>
                    <plugin>
                        <groupId>org.apache.maven.plugins</groupId>
                        <artifactId>maven-javadoc-plugin</artifactId>
                        <version>${maven-javadoc-plugin.version}</version>
                        <configuration>
                            <show>protected</show>
                            <charset>UTF-8</charset>
                            <encoding>UTF-8</encoding>
                            <docencoding>UTF-8</docencoding>
                            <doclint>none</doclint>
                            <failOnError>false</failOnError>
                        </configuration>
                        <executions>
                            <execution>
                                <id>attach-javadocs</id>
                                <phase>package</phase>
                                <goals>
                                    <goal>jar</goal>
                                </goals>
                            </execution>
                        </executions>
                    </plugin>
                    <plugin>
                        <groupId>org.simplify4u.plugins</groupId>
                        <artifactId>sign-maven-plugin</artifactId>
                        <version>${sign-maven-plugin.version}</version>
                        <executions>
                            <execution>
                                <id>sign-artifacts</id>
                                <phase>verify</phase>
                                <goals>
                                    <goal>sign</goal>
                                </goals>
                            </execution>
                        </executions>
                    </plugin>
                    <plugin>
                        <groupId>org.sonatype.central</groupId>
                        <artifactId>central-publishing-maven-plugin</artifactId>
                        <version>${central-publishing-maven-plugin.version}</version>
                        <extensions>true</extensions>
                        <configuration>
                            <publishingServerId>central</publishingServerId>
                            <deploymentName>shengyu-core-1.0.0</deploymentName>
                            <autoPublish>true</autoPublish>
                            <waitUntil>published</waitUntil>
                        </configuration>
                    </plugin>
                </plugins>
            </build>
        </profile>
    </profiles>
</project>
EOF

# 6. 生成对外暴露的 BOM 文件 (shengyu-core-bom/pom.xml)
echo "6. 生成 shengyu-core-bom/pom.xml..."
cat << 'EOF' > "${TARGET_DIR}/shengyu-core-bom/pom.xml"
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <groupId>io.github.jinzheyi</groupId>
    <artifactId>shengyu-core-bom</artifactId>
    <version>1.0.0</version>
    <packaging>pom</packaging>

    <name>${project.artifactId}</name>
    <description>圣钰 SaaS 核心 BOM，对外提供统一版本依赖管理</description>
    <url>https://github.com/jinzheyi/shengyu-core</url>

    <licenses>
        <license>
            <name>The Apache Software License, Version 2.0</name>
            <url>https://www.apache.org/licenses/LICENSE-2.0.txt</url>
            <distribution>repo</distribution>
        </license>
    </licenses>

    <developers>
        <developer>
            <id>jinzheyi</id>
            <name>Jin Zheyi</name>
            <email>jin_zheyicn@qq.com</email>
            <roles>
                <role>Project Manager</role>
                <role>Architect</role>
            </roles>
            <timezone>+8</timezone>
        </developer>
    </developers>

    <scm>
        <connection>scm:git:git://github.com/jinzheyi/shengyu-core.git</connection>
        <developerConnection>scm:git:ssh://github.com:jinzheyi/shengyu-core.git</developerConnection>
        <url>https://github.com/jinzheyi/shengyu-core</url>
        <tag>HEAD</tag>
    </scm>

    <dependencyManagement>
        <dependencies>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-common</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-banner</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-web</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-mybatis</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-redis</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-security</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-test</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-monitor</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-protection</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-job</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-mq</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-excel</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-desensitize</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-operatelog</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-sms</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-tenant</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-data-permission</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-error-code</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-biz-ip</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-captcha</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-file</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-flowlong</artifactId>
                <version>1.0.0</version>
            </dependency>
            <dependency>
                <groupId>io.github.jinzheyi</groupId>
                <artifactId>shengyu-spring-boot-starter-websocket</artifactId>
                <version>1.0.0</version>
            </dependency>
        </dependencies>
    </dependencyManagement>

</project>
EOF

# 7. 递归修正子模块中的 parent GAV 为 io.github.jinzheyi:shengyu-core:1.0.0
echo "7. 修正各子模块 pom.xml 的 parent 声明..."
for mod in "${CORE_MODULES[@]}"; do
    SUB_POM="${TARGET_DIR}/${mod}/pom.xml"
    if [ -f "${SUB_POM}" ]; then
        # 替换 parent groupId 为 io.github.jinzheyi
        sed -i '' 's|<groupId>com.shengyu.boot</groupId>|<groupId>io.github.jinzheyi</groupId>|g' "${SUB_POM}"
        sed -i '' 's|<artifactId>shengyu-framework</artifactId>|<artifactId>shengyu-core</artifactId>|g' "${SUB_POM}"
        sed -i '' 's|<version>\${revision}</version>|<version>1.0.0</version>|g' "${SUB_POM}"
        sed -i '' 's|<url>https://gitee.com/jinzheyi/yubb-saas-pro</url>|<url>https://github.com/jinzheyi/shengyu-core</url>|g' "${SUB_POM}"
    fi
done

# 8. 为所有子模块补全完整的发布元数据与依赖版本号（符合 Central Portal 自包含 POM 规范）
echo "8. 注入自包含发布元数据与依赖版本..."
/usr/bin/python3 "${SCRIPT_DIR}/enrich-submodule-poms.py" "${TARGET_DIR}"

echo "=========================================================="
echo "shengyu-core 独立工程抽取完成！"
echo "工程位置: ${TARGET_DIR}"
echo "可进入该目录执行测试构建:"
echo "  cd ${TARGET_DIR} && mvn clean test-compile"
echo "=========================================================="
