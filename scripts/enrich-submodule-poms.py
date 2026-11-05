#!/usr/bin/env python3
import os
import re
import xml.etree.ElementTree as ET

def parse_pom_dependencies(pom_path, versions):
    if not os.path.exists(pom_path):
        return
    tree = ET.parse(pom_path)
    root = tree.getroot()
    ns = {"mvn": root.tag.split("}")[0].strip("{")} if "}" in root.tag else {}
    prefix = "mvn:" if ns else ""
    
    # 提取 properties
    props = {}
    props_node = root.find(f"{prefix}properties", ns)
    if props_node is not None:
        for child in props_node:
            tag = child.tag.split("}")[-1]
            props[tag] = child.text
    
    # 提取 dependencyManagement
    dep_mgmt = root.find(f"{prefix}dependencyManagement", ns)
    if dep_mgmt is not None:
        deps = dep_mgmt.find(f"{prefix}dependencies", ns)
        if deps is not None:
            for d in deps.findall(f"{prefix}dependency", ns):
                gid_node = d.find(f"{prefix}groupId", ns)
                aid_node = d.find(f"{prefix}artifactId", ns)
                ver_node = d.find(f"{prefix}version", ns)
                if gid_node is not None and aid_node is not None and ver_node is not None:
                    gid = gid_node.text.strip()
                    aid = aid_node.text.strip()
                    ver = ver_node.text.strip()
                    if ver.startswith("${") and ver.endswith("}"):
                        prop_key = ver[2:-1]
                        ver = props.get(prop_key, ver)
                    versions[(gid, aid)] = ver
                    if aid not in [k[1] for k in versions if k[0]]:
                        versions[("", aid)] = ver

def get_managed_versions(dep_pom_path, bom_pom_path):
    versions = {}
    
    # 1. 优先加载 spring-boot-dependencies
    user_home = os.path.expanduser("~")
    spring_boot_pom = os.path.join(user_home, ".m2/repository/org/springframework/boot/spring-boot-dependencies/2.7.18/spring-boot-dependencies-2.7.18.pom")
    parse_pom_dependencies(spring_boot_pom, versions)

    # 2. 从 dependencies pom 提取
    parse_pom_dependencies(dep_pom_path, versions)
    
    # 3. 常见默认补充
    hardcoded = {
        ("com.mysql", "mysql-connector-j"): "8.0.33",
        ("com.oracle.database.jdbc", "ojdbc8"): "19.3.0.0",
        ("org.postgresql", "postgresql"): "42.3.8",
        ("com.microsoft.sqlserver", "mssql-jdbc"): "10.2.3.jre8",
        ("jakarta.servlet", "jakarta.servlet-api"): "4.0.4",
        ("jakarta.validation", "jakarta.validation-api"): "2.0.2",
        ("io.micrometer", "micrometer-registry-prometheus"): "1.9.17",
        ("io.micrometer", "micrometer-core"): "1.9.17",
        ("io.netty", "netty-all"): "4.1.101.Final",
        ("com.h2database", "h2"): "2.1.214",
        ("org.aspectj", "aspectjweaver"): "1.9.7",
        ("org.slf4j", "slf4j-api"): "1.7.36",
        ("com.fasterxml.jackson.core", "jackson-databind"): "2.13.5",
        ("com.fasterxml.jackson.core", "jackson-core"): "2.13.5",
        ("com.fasterxml.jackson.core", "jackson-annotations"): "2.13.5",
        ("com.fasterxml.jackson.datatype", "jackson-datatype-jsr310"): "2.13.5",
    }
    for k, v in hardcoded.items():
        versions[k] = v
        versions[("", k[1])] = v

    # 4. 内部模块默认 1.0.0
    versions[("io.github.jinzheyi", "")] = "1.0.0"
    return versions

METADATA_SNIPPET = """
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
        <developerConnection>scm:git:ssh://github.com/jinzheyi/shengyu-core.git</developerConnection>
        <url>https://github.com/jinzheyi/shengyu-core</url>
        <tag>HEAD</tag>
    </scm>
"""

def enrich_pom(pom_path, versions):
    with open(pom_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # 0. 确保顶级拥有明确的 groupId 和 version (Central Portal 严格要求每个 POM 自包含独立坐标)
    if "</parent>" in content:
        p_end = content.find("</parent>") + len("</parent>")
        head = content[:p_end]
        tail = content[p_end:]
        # 检查 tail 中的第一个 artifactId
        m = re.search(r"(\s*<artifactId>([^<]+)</artifactId>)", tail)
        if m:
            art_decl = m.group(1)
            before_art = tail[:m.start()]
            after_art = tail[m.end():]
            new_decl = art_decl
            if "<groupId>" not in before_art:
                new_decl = "\n    <groupId>io.github.jinzheyi</groupId>" + new_decl
            # 检查在 dependencies 之前是否有顶级 version
            prefix_until_deps = (tail.split("<dependencies>")[0] if "<dependencies>" in tail else tail)
            if "<version>" not in prefix_until_deps:
                new_decl = new_decl + "\n    <version>1.0.0</version>"
            tail = before_art + new_decl + after_art
            content = head + tail

    # 1. 注入 licenses, developers, scm
    if "<licenses>" not in content:
        if "<dependencies>" in content:
            content = content.replace("<dependencies>", METADATA_SNIPPET + "\n    <dependencies>", 1)
        elif "<build>" in content:
            content = content.replace("<build>", METADATA_SNIPPET + "\n    <build>", 1)
        else:
            content = content.replace("</project>", METADATA_SNIPPET + "\n</project>", 1)

    # 2. 为没有 version 的 dependency 补全 version
    def dep_replacer(match):
        dep_str = match.group(0)
        if "<version>" in dep_str:
            return dep_str
        
        gid_m = re.search(r"<groupId>([^<]+)</groupId>", dep_str)
        aid_m = re.search(r"<artifactId>([^<]+)</artifactId>", dep_str)
        if not gid_m or not aid_m:
            return dep_str
        
        gid = gid_m.group(1).strip()
        aid = aid_m.group(1).strip()
        
        # 查找版本
        ver = None
        if gid.startswith("io.github.jinzheyi"):
            ver = "1.0.0"
        elif (gid, aid) in versions:
            ver = versions[(gid, aid)]
        elif ("", aid) in versions:
            ver = versions[("", aid)]
        elif gid.startswith("org.springframework.boot"):
            ver = "2.7.18"
        elif gid.startswith("org.springframework.security"):
            ver = "5.8.16"
        elif gid.startswith("org.springframework"):
            ver = "5.3.39"
        
        if ver and not ver.startswith("${"):
            return dep_str.replace(f"</artifactId>", f"</artifactId>\n            <version>{ver}</version>", 1)
        return dep_str

    content = re.sub(r"<dependency>.*?</dependency>", dep_replacer, content, flags=re.DOTALL)

    with open(pom_path, 'w', encoding='utf-8') as f:
        f.write(content)

def main(core_dir):
    dep_pom = os.path.join(core_dir, "shengyu-core-dependencies", "pom.xml")
    bom_pom = os.path.join(core_dir, "shengyu-core-bom", "pom.xml")
    versions = get_managed_versions(dep_pom, bom_pom)
    
    for item in os.listdir(core_dir):
        sub_dir = os.path.join(core_dir, item)
        if os.path.isdir(sub_dir) and not item.startswith("."):
            pom_path = os.path.join(sub_dir, "pom.xml")
            if os.path.exists(pom_path):
                print(f"Enriching {item}/pom.xml ...")
                enrich_pom(pom_path, versions)

if __name__ == "__main__":
    import sys
    target = sys.argv[1] if len(sys.argv) > 1 else "extracted-core/shengyu-core"
    main(target)
    print("All submodules POMs enriched successfully!")
