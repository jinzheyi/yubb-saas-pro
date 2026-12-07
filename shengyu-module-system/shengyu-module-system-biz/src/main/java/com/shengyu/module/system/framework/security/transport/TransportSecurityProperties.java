package com.shengyu.module.system.framework.security.transport;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/**
 * 全链路接口传输加密与防重放配置
 */
@ConfigurationProperties(prefix = "shengyu.security.transport")
@Data
public class TransportSecurityProperties {

    /**
     * 是否启用传输安全网关过滤器（默认开启；未携带 X-Sec-Key-Id 时若 forceEncrypt=false 则兼容放行）
     */
    private boolean enable = true;

    /**
     * 是否强制所有接口必须加密（生产环境严格模式可设为 true；默认 false 兼容 Web 管理端/Swagger）
     */
    private boolean forceEncrypt = false;

    /**
     * 防重放时间窗口（毫秒，默认 60 秒）
     */
    private long replayWindowMs = 60_000L;

    /**
     * 会话密钥 Redis TTL（秒，默认 24 小时）
     */
    private long keyTtlSeconds = 86_400L;

    /**
     * 可选：固定 Base64 PKCS8 RSA 私钥（多实例集群部署时建议配置同一密钥对；留空则自动生成/Redis 共享）
     */
    private String rsaPrivateKey;

    /**
     * 可选：固定 Base64 X509 RSA 公钥
     */
    private String rsaPublicKey;

    /**
     * 跳过传输加密检查的 URL 路径前缀/Ant 路径
     */
    private List<String> excludeUrls = new ArrayList<>(Arrays.asList(
            "/app-api/system/security/**",
            "/admin-api/system/security/**",
            "/actuator/**",
            "/doc.html",
            "/v3/api-docs/**",
            "/swagger-ui/**",
            "/app-api/infra/file/**",
            "/admin-api/infra/file/**"
    ));

}
