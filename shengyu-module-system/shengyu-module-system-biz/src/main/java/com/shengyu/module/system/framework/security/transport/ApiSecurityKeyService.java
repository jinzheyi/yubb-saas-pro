package com.shengyu.module.system.framework.security.transport;

import cn.hutool.core.util.IdUtil;
import cn.hutool.core.util.StrUtil;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.StringRedisTemplate;

import jakarta.annotation.PostConstruct;
import javax.crypto.Cipher;
import javax.crypto.Mac;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.OAEPParameterSpec;
import javax.crypto.spec.PSource;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.security.spec.MGF1ParameterSpec;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.X509EncodedKeySpec;
import java.time.Duration;
import java.util.Base64;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 全链路传输安全密钥与加解密核心服务
 * <p>
 * 1. RSA-2048-OAEP (SHA-256 + MGF1-SHA256) 动态握手协商 256-bit 会话密钥
 * 2. AES-256-GCM (12B IV + 128-bit Tag + AAD) 透明加解密请求与响应
 * 3. HMAC-SHA256 防篡改签名 + Redis Nonce 防重放
 */
@Slf4j
public class ApiSecurityKeyService {

    private static final String REDIS_KEY_PREFIX = "im:sec:key:";
    private static final String REDIS_NONCE_PREFIX = "im:sec:nonce:";
    private static final String REDIS_RSA_PRIV = "im:sec:rsa:private";
    private static final String REDIS_RSA_PUB = "im:sec:rsa:public";

    private static final OAEPParameterSpec OAEP_SHA256_SPEC = new OAEPParameterSpec(
            "SHA-256",
            "MGF1",
            MGF1ParameterSpec.SHA256,
            PSource.PSpecified.DEFAULT
    );

    private final TransportSecurityProperties properties;
    private final StringRedisTemplate redisTemplate;
    private final SecureRandom secureRandom = new SecureRandom();

    /**
     * 本地兜底缓存（当 Redis 瞬断或本地无 Redis 时兜底）
     */
    private final Map<String, byte[]> localSessionKeys = new ConcurrentHashMap<>();
    private final Map<String, Long> localNonces = new ConcurrentHashMap<>();

    private PrivateKey rsaPrivateKey;
    private PublicKey rsaPublicKey;
    private String rsaPublicKeyBase64;

    public ApiSecurityKeyService(TransportSecurityProperties properties,
                                 StringRedisTemplate redisTemplate) {
        this.properties = properties;
        this.redisTemplate = redisTemplate;
    }

    @PostConstruct
    public void init() {
        try {
            if (StrUtil.isNotBlank(properties.getRsaPrivateKey())
                    && StrUtil.isNotBlank(properties.getRsaPublicKey())) {
                KeyFactory kf = KeyFactory.getInstance("RSA");
                byte[] privBytes = Base64.getDecoder().decode(properties.getRsaPrivateKey().trim());
                byte[] pubBytes = Base64.getDecoder().decode(properties.getRsaPublicKey().trim());
                this.rsaPrivateKey = kf.generatePrivate(new PKCS8EncodedKeySpec(privBytes));
                this.rsaPublicKey = kf.generatePublic(new X509EncodedKeySpec(pubBytes));
                this.rsaPublicKeyBase64 = Base64.getEncoder().encodeToString(this.rsaPublicKey.getEncoded());
                log.info("[TransportSecurity] 已从配置加载 RSA-2048 握手密钥对");
                return;
            }

            // 优先尝试从 Redis 加载集群共享的 RSA 密钥对
            if (redisTemplate != null) {
                try {
                    String cachedPriv = redisTemplate.opsForValue().get(REDIS_RSA_PRIV);
                    String cachedPub = redisTemplate.opsForValue().get(REDIS_RSA_PUB);
                    if (StrUtil.isNotBlank(cachedPriv) && StrUtil.isNotBlank(cachedPub)) {
                        KeyFactory kf = KeyFactory.getInstance("RSA");
                        this.rsaPrivateKey = kf.generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(cachedPriv)));
                        this.rsaPublicKey = kf.generatePublic(new X509EncodedKeySpec(Base64.getDecoder().decode(cachedPub)));
                        this.rsaPublicKeyBase64 = cachedPub;
                        log.info("[TransportSecurity] 已从 Redis 加载集群共享 RSA-2048 握手密钥对");
                        return;
                    }
                } catch (Exception e) {
                    log.warn("[TransportSecurity] 读取 Redis RSA 密钥对失败，将生成新密钥对: {}", e.getMessage());
                }
            }

            KeyPairGenerator kpg = KeyPairGenerator.getInstance("RSA");
            kpg.initialize(2048, secureRandom);
            KeyPair kp = kpg.generateKeyPair();
            this.rsaPrivateKey = kp.getPrivate();
            this.rsaPublicKey = kp.getPublic();
            this.rsaPublicKeyBase64 = Base64.getEncoder().encodeToString(this.rsaPublicKey.getEncoded());

            if (redisTemplate != null) {
                try {
                    String privB64 = Base64.getEncoder().encodeToString(this.rsaPrivateKey.getEncoded());
                    redisTemplate.opsForValue().setIfAbsent(REDIS_RSA_PRIV, privB64, Duration.ofDays(30));
                    redisTemplate.opsForValue().setIfAbsent(REDIS_RSA_PUB, this.rsaPublicKeyBase64, Duration.ofDays(30));
                } catch (Exception e) {
                    log.warn("[TransportSecurity] 写入 Redis RSA 密钥对失败（仅本机内存有效）: {}", e.getMessage());
                }
            }
            log.info("[TransportSecurity] 已生成 RSA-2048 握手密钥对");
        } catch (Exception e) {
            throw new IllegalStateException("初始化传输加密 RSA 密钥对失败", e);
        }
    }

    public String getPublicKeyBase64() {
        return rsaPublicKeyBase64;
    }

    /**
     * 解密客户端通过 RSA-OAEP-SHA256 加密提交的 32 字节 AES-256 会话密钥并生成 keyId
     */
    public HandshakeResult registerSessionKey(String encryptedKeyBase64) {
        try {
            byte[] cipherBytes = Base64.getDecoder().decode(encryptedKeyBase64);
            Cipher cipher = Cipher.getInstance("RSA/ECB/OAEPWithSHA-256AndMGF1Padding");
            cipher.init(Cipher.DECRYPT_MODE, rsaPrivateKey, OAEP_SHA256_SPEC);
            byte[] aesKey = cipher.doFinal(cipherBytes);
            if (aesKey.length != 32) {
                throw new IllegalArgumentException("无效的会话密钥长度: " + aesKey.length);
            }

            String keyId = IdUtil.fastSimpleUUID();
            long ttlSec = Math.max(60L, properties.getKeyTtlSeconds());
            long expireAt = System.currentTimeMillis() + ttlSec * 1000L;

            localSessionKeys.put(keyId, aesKey);
            if (redisTemplate != null) {
                try {
                    redisTemplate.opsForValue().set(
                            REDIS_KEY_PREFIX + keyId,
                            Base64.getEncoder().encodeToString(aesKey),
                            Duration.ofSeconds(ttlSec)
                    );
                } catch (Exception e) {
                    log.warn("[TransportSecurity] 保存会话密钥到 Redis 失败: {}", e.getMessage());
                }
            }
            return new HandshakeResult(keyId, expireAt);
        } catch (Exception e) {
            throw new IllegalArgumentException("握手密钥解密失败: " + e.getMessage(), e);
        }
    }

    public byte[] getSessionKey(String keyId) {
        if (StrUtil.isBlank(keyId)) {
            return null;
        }
        byte[] cached = localSessionKeys.get(keyId);
        if (cached != null) {
            return cached;
        }
        if (redisTemplate != null) {
            try {
                String b64 = redisTemplate.opsForValue().get(REDIS_KEY_PREFIX + keyId);
                if (StrUtil.isNotBlank(b64)) {
                    byte[] key = Base64.getDecoder().decode(b64);
                    localSessionKeys.put(keyId, key);
                    return key;
                }
            } catch (Exception e) {
                log.warn("[TransportSecurity] 从 Redis 读取会话密钥失败: {}", e.getMessage());
            }
        }
        return null;
    }

    /**
     * 消费一次性 Nonce（防重放攻击）
     */
    public boolean consumeNonce(String nonce) {
        if (StrUtil.isBlank(nonce) || nonce.length() < 8 || nonce.length() > 128) {
            return false;
        }
        if (redisTemplate != null) {
            try {
                Boolean ok = redisTemplate.opsForValue().setIfAbsent(
                        REDIS_NONCE_PREFIX + nonce,
                        "1",
                        Duration.ofMillis(Math.max(120_000L, properties.getReplayWindowMs() * 2))
                );
                return Boolean.TRUE.equals(ok);
            } catch (Exception e) {
                log.warn("[TransportSecurity] Redis Nonce 校验降级到本地缓存: {}", e.getMessage());
            }
        }
        long now = System.currentTimeMillis();
        if (localNonces.size() > 50_000) {
            localNonces.entrySet().removeIf(entry -> entry.getValue() < now);
        }
        Long prev = localNonces.putIfAbsent(nonce, now + Math.max(120_000L, properties.getReplayWindowMs() * 2));
        return prev == null;
    }

    public String hmacSha256Base64(byte[] key, String message) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(key, "HmacSHA256"));
            byte[] digest = mac.doFinal(message.getBytes(StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(digest);
        } catch (Exception e) {
            throw new IllegalStateException("HMAC 计算失败", e);
        }
    }

    public boolean verifyHmacSha256Base64(byte[] key, String message, String expectedBase64) {
        if (StrUtil.isBlank(expectedBase64)) {
            return false;
        }
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(key, "HmacSHA256"));
            byte[] actual = mac.doFinal(message.getBytes(StandardCharsets.UTF_8));
            byte[] expected = Base64.getDecoder().decode(expectedBase64.trim());
            return MessageDigest.isEqual(actual, expected);
        } catch (Exception e) {
            return false;
        }
    }

    public byte[] decryptAesGcm(byte[] key, byte[] iv, byte[] aad, byte[] cipherBytes) {
        try {
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, iv));
            if (aad != null && aad.length > 0) {
                cipher.updateAAD(aad);
            }
            return cipher.doFinal(cipherBytes);
        } catch (Exception e) {
            throw new IllegalArgumentException("AES-GCM 解密失败", e);
        }
    }

    public EncryptedPayload encryptAesGcm(byte[] key, byte[] aad, byte[] plainBytes) {
        try {
            byte[] iv = new byte[12];
            secureRandom.nextBytes(iv);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, iv));
            if (aad != null && aad.length > 0) {
                cipher.updateAAD(aad);
            }
            byte[] cipherBytes = cipher.doFinal(plainBytes);
            return new EncryptedPayload(
                    Base64.getEncoder().encodeToString(iv),
                    Base64.getEncoder().encodeToString(cipherBytes)
            );
        } catch (Exception e) {
            throw new IllegalStateException("AES-GCM 加密失败", e);
        }
    }

    public String randomNonce() {
        byte[] bytes = new byte[16];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    public static class HandshakeResult {
        private final String keyId;
        private final long expireAt;

        public HandshakeResult(String keyId, long expireAt) {
            this.keyId = keyId;
            this.expireAt = expireAt;
        }

        public String getKeyId() {
            return keyId;
        }

        public long getExpireAt() {
            return expireAt;
        }
    }

    public static class EncryptedPayload {
        private final String iv;
        private final String data;

        public EncryptedPayload(String iv, String data) {
            this.iv = iv;
            this.data = data;
        }

        public String getIv() {
            return iv;
        }

        public String getData() {
            return data;
        }
    }

}
