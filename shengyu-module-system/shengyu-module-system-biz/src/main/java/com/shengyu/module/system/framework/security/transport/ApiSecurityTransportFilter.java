package com.shengyu.module.system.framework.security.transport;

import cn.hutool.core.util.StrUtil;
import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.servlet.ServletUtils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.MediaType;
import org.springframework.util.AntPathMatcher;
import org.springframework.util.StreamUtils;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingResponseWrapper;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ReadListener;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletInputStream;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletRequestWrapper;
import jakarta.servlet.http.HttpServletResponse;
import java.io.BufferedReader;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.Collections;

/**
 * 全链路接口传输加密、HMAC 防篡改、Timestamp+Nonce 防重放过滤器
 */
@Slf4j
@RequiredArgsConstructor
public class ApiSecurityTransportFilter extends OncePerRequestFilter {

    public static final String HEADER_KEY_ID = "X-Sec-Key-Id";
    public static final String HEADER_TIMESTAMP = "X-Sec-Timestamp";
    public static final String HEADER_NONCE = "X-Sec-Nonce";
    public static final String HEADER_SIGN = "X-Sec-Sign";
    public static final String HEADER_IV = "X-Sec-Iv";
    public static final String HEADER_ENCRYPTED = "X-Sec-Encrypted";
    public static final String HEADER_REKEY = "X-Sec-Rekey";

    private static final int CODE_REKEY = 499;

    private final TransportSecurityProperties properties;
    private final ApiSecurityKeyService keyService;
    private final AntPathMatcher pathMatcher = new AntPathMatcher();

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        if (!properties.isEnable()) {
            return true;
        }
        if ("OPTIONS".equalsIgnoreCase(request.getMethod())) {
            return true;
        }
        String uri = request.getRequestURI();
        for (String pattern : properties.getExcludeUrls()) {
            if (pathMatcher.match(pattern, uri)) {
                return true;
            }
        }
        return false;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String keyId = request.getHeader(HEADER_KEY_ID);
        if (StrUtil.isBlank(keyId)) {
            if (properties.isForceEncrypt()) {
                writeError(response, 403, "请求缺少安全加密头");
                return;
            }
            filterChain.doFilter(request, response);
            return;
        }

        byte[] aesKey = keyService.getSessionKey(keyId);
        if (aesKey == null) {
            response.setHeader(HEADER_REKEY, "1");
            writeError(response, CODE_REKEY, "安全会话已过期，请重新握手");
            return;
        }

        // 1. 时间窗口校验（防延迟重放）
        String tsStr = request.getHeader(HEADER_TIMESTAMP);
        long timestamp;
        try {
            timestamp = Long.parseLong(tsStr);
        } catch (Exception e) {
            writeError(response, 403, "无效的安全时间戳");
            return;
        }
        long now = System.currentTimeMillis();
        if (Math.abs(now - timestamp) > properties.getReplayWindowMs()) {
            writeError(response, 403, "请求时间戳超出允许窗口，已拦截");
            return;
        }

        // 2. 一次性 Nonce 校验（防重放攻击）
        String nonce = request.getHeader(HEADER_NONCE);
        if (!keyService.consumeNonce(nonce)) {
            writeError(response, 403, "重复或非法的安全 Nonce，已拦截");
            return;
        }

        String method = request.getMethod().toUpperCase();
        String uri = request.getRequestURI();
        String query = StrUtil.nullToEmpty(request.getQueryString());
        String contentType = StrUtil.nullToEmpty(request.getContentType()).toLowerCase();
        boolean isMultipart = contentType.startsWith("multipart/");

        HttpServletRequest effectiveRequest = request;
        String bodyForSign = "";

        if (!isMultipart && ("POST".equals(method) || "PUT".equals(method)
                || "PATCH".equals(method) || "DELETE".equals(method))) {
            byte[] rawBody = StreamUtils.copyToByteArray(request.getInputStream());
            String rawText = new String(rawBody, StandardCharsets.UTF_8);
            bodyForSign = rawText;

            if (StrUtil.isNotBlank(rawText) && contentType.contains("json")) {
                try {
                    JSONObject envelope = JSONUtil.parseObj(rawText);
                    String ivB64 = envelope.getStr("iv");
                    String dataB64 = envelope.getStr("data");
                    if (StrUtil.isNotBlank(ivB64) && StrUtil.isNotBlank(dataB64)) {
                        // 3. 先验签密文，再解密（Encrypt-then-MAC，使用规范化 iv.data 避免 JSON 键序差异）
                        String signPayload = buildSignPayload(method, uri, query, tsStr, nonce, ivB64 + "." + dataB64);
                        if (!keyService.verifyHmacSha256Base64(aesKey, signPayload, request.getHeader(HEADER_SIGN))) {
                            writeError(response, 403, "请求签名校验失败");
                            return;
                        }
                        byte[] iv = Base64.getDecoder().decode(ivB64);
                        byte[] cipherBytes = Base64.getDecoder().decode(dataB64);
                        byte[] aad = (keyId + "|" + tsStr + "|" + nonce).getBytes(StandardCharsets.UTF_8);
                        byte[] plainBytes = keyService.decryptAesGcm(aesKey, iv, aad, cipherBytes);
                        effectiveRequest = new DecryptedBodyRequestWrapper(request, plainBytes);
                    } else {
                        String signPayload = buildSignPayload(method, uri, query, tsStr, nonce, rawText);
                        if (!keyService.verifyHmacSha256Base64(aesKey, signPayload, request.getHeader(HEADER_SIGN))) {
                            writeError(response, 403, "请求签名校验失败");
                            return;
                        }
                        effectiveRequest = new DecryptedBodyRequestWrapper(request, rawBody);
                    }
                } catch (Exception ex) {
                    log.warn("[TransportSecurity] 请求解密失败 uri={}, err={}", uri, ex.getMessage());
                    writeError(response, 403, "请求解密或验签失败");
                    return;
                }
            } else {
                String signPayload = buildSignPayload(method, uri, query, tsStr, nonce, bodyForSign);
                if (!keyService.verifyHmacSha256Base64(aesKey, signPayload, request.getHeader(HEADER_SIGN))) {
                    writeError(response, 403, "请求签名校验失败");
                    return;
                }
                if (rawBody.length > 0) {
                    effectiveRequest = new DecryptedBodyRequestWrapper(request, rawBody);
                }
            }
        } else {
            String signPayload = buildSignPayload(method, uri, query, tsStr, nonce, "");
            if (!keyService.verifyHmacSha256Base64(aesKey, signPayload, request.getHeader(HEADER_SIGN))) {
                writeError(response, 403, "请求签名校验失败");
                return;
            }
        }

        // 4. 执行业务链并缓冲响应
        ContentCachingResponseWrapper responseWrapper = new ContentCachingResponseWrapper(response);
        filterChain.doFilter(effectiveRequest, responseWrapper);

        // 5. 透明加密 JSON 响应
        byte[] respBytes = responseWrapper.getContentAsByteArray();
        String respContentType = StrUtil.nullToEmpty(responseWrapper.getContentType()).toLowerCase();
        if (respBytes.length > 0 && respContentType.contains("application/json")) {
            String respTs = String.valueOf(System.currentTimeMillis());
            String respNonce = keyService.randomNonce();
            byte[] aad = (keyId + "|" + respTs + "|" + respNonce).getBytes(StandardCharsets.UTF_8);
            ApiSecurityKeyService.EncryptedPayload encrypted = keyService.encryptAesGcm(aesKey, aad, respBytes);

            JSONObject outJson = new JSONObject();
            outJson.set("iv", encrypted.getIv());
            outJson.set("data", encrypted.getData());
            String outStr = outJson.toString();

            String respSignPayload = buildSignPayload("RESP", uri, "", respTs, respNonce,
                    encrypted.getIv() + "." + encrypted.getData());
            String respSign = keyService.hmacSha256Base64(aesKey, respSignPayload);

            response.resetBuffer();
            response.setHeader(HEADER_ENCRYPTED, "1");
            response.setHeader(HEADER_IV, encrypted.getIv());
            response.setHeader(HEADER_TIMESTAMP, respTs);
            response.setHeader(HEADER_NONCE, respNonce);
            response.setHeader(HEADER_SIGN, respSign);
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            response.setCharacterEncoding(StandardCharsets.UTF_8.name());
            byte[] outBytes = outStr.getBytes(StandardCharsets.UTF_8);
            response.setContentLength(outBytes.length);
            response.getOutputStream().write(outBytes);
            response.getOutputStream().flush();
            return;
        }

        responseWrapper.copyBodyToResponse();
    }

    private String buildSignPayload(String method, String uri, String query,
                                    String timestamp, String nonce, String body) {
        return method + "\n" + uri + "\n" + StrUtil.nullToEmpty(query) + "\n"
                + timestamp + "\n" + nonce + "\n" + StrUtil.nullToEmpty(body);
    }

    private void writeError(HttpServletResponse response, int code, String msg) {
        response.setStatus(HttpServletResponse.SC_OK);
        ServletUtils.writeJSON(response, CommonResult.error(code, msg));
    }

    private static final class DecryptedBodyRequestWrapper extends HttpServletRequestWrapper {

        private final byte[] body;

        DecryptedBodyRequestWrapper(HttpServletRequest request, byte[] body) {
            super(request);
            this.body = body != null ? body : new byte[0];
        }

        @Override
        public int getContentLength() {
            return body.length;
        }

        @Override
        public long getContentLengthLong() {
            return body.length;
        }

        @Override
        public ServletInputStream getInputStream() {
            ByteArrayInputStream bais = new ByteArrayInputStream(body);
            return new ServletInputStream() {
                @Override
                public boolean isFinished() {
                    return bais.available() == 0;
                }

                @Override
                public boolean isReady() {
                    return true;
                }

                @Override
                public void setReadListener(ReadListener readListener) {
                }

                @Override
                public int read() {
                    return bais.read();
                }
            };
        }

        @Override
        public BufferedReader getReader() {
            return new BufferedReader(new InputStreamReader(getInputStream(), StandardCharsets.UTF_8));
        }

    }

}
