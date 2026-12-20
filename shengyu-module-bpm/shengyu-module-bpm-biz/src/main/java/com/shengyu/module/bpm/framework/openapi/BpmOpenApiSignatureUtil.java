package com.shengyu.module.bpm.framework.openapi;

import cn.hutool.crypto.digest.HMac;
import cn.hutool.crypto.digest.HmacAlgorithm;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Locale;

/**
 * 流程 OpenAPI 签名工具：HMAC-SHA256。
 *
 * <p>签名串 = HTTP方法 + "\n" + 请求路径 + "\n" + 时间戳 + "\n" + 随机数 + "\n" + body的SHA-256十六进制，
 * 签名 = HMAC-SHA256(appSecret, 签名串) 的十六进制小写。时间戳误差超过 300 秒拒绝（防重放）。</p>
 */
public final class BpmOpenApiSignatureUtil {

    /** 时间戳允许误差（秒） */
    public static final long MAX_SKEW_SECONDS = 300L;

    private BpmOpenApiSignatureUtil() {
    }

    public static String bodySha256Hex(String body) {
        String b = body == null ? "" : body;
        return cn.hutool.crypto.digest.DigestUtil.sha256Hex(b.getBytes(StandardCharsets.UTF_8));
    }

    public static String sign(String appSecret, String method, String path, String timestamp, String nonce, String body) {
        String raw = method.toUpperCase() + "\n" + path + "\n" + timestamp + "\n" + nonce + "\n" + bodySha256Hex(body);
        HMac hmac = new HMac(HmacAlgorithm.HmacSHA256, appSecret.getBytes(StandardCharsets.UTF_8));
        return hmac.digestHex(raw.getBytes(StandardCharsets.UTF_8));
    }

    public static boolean verify(String appSecret, String method, String path, String timestamp, String nonce, String body, String signature) {
        if (appSecret == null || signature == null || timestamp == null || nonce == null || nonce.trim().isEmpty()) {
            return false;
        }
        // 时间戳防重放
        try {
            long ts = Long.parseLong(timestamp);
            long now = System.currentTimeMillis() / 1000L;
            if (Math.abs(now - ts) > MAX_SKEW_SECONDS) {
                return false;
            }
        } catch (NumberFormatException e) {
            return false;
        }
        String expected = sign(appSecret, method, path, timestamp, nonce, body);
        return MessageDigest.isEqual(
                expected.toLowerCase(Locale.ROOT).getBytes(StandardCharsets.UTF_8),
                signature.toLowerCase(Locale.ROOT).getBytes(StandardCharsets.UTF_8));
    }
}
