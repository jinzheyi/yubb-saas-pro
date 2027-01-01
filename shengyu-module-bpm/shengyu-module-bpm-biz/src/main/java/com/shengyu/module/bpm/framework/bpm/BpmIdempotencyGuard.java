package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

import java.time.Duration;

/**
 * BPM 写接口统一幂等防重守卫（支持 Web 管理端与 App 移动端）。
 *
 * <p>读取请求头 {@code X-Idempotency-Key}，基于租户 + 用户 + 动作维度在 Redis 中加 30 秒互斥标记，
 * 防止弱网重试或快速连点导致重复发起流程或二次审批。</p>
 */
@Component
public class BpmIdempotencyGuard {

    public static final String HEADER_IDEMPOTENCY_KEY = "X-Idempotency-Key";
    private static final Duration IDEMPOTENCY_TTL = Duration.ofSeconds(30);

    @Autowired(required = false)
    private StringRedisTemplate stringRedisTemplate;

    public void guard(HttpServletRequest request, String action) {
        guardWithRedis(request, action, stringRedisTemplate);
    }

    public static void guardWithRedis(HttpServletRequest request, String action, StringRedisTemplate redisTemplate) {
        if (request == null || redisTemplate == null) {
            return;
        }
        String key = request.getHeader(HEADER_IDEMPOTENCY_KEY);
        if (CharSequenceUtil.isBlank(key)) {
            return;
        }
        LoginUser loginUser = UserSession.getLoginUser();
        String uid = loginUser != null && loginUser.getId() != null ? String.valueOf(loginUser.getId()) : "0";
        String tid = TenantContextHolder.getTenantId() != null ? String.valueOf(TenantContextHolder.getTenantId()) : "0";
        String redisKey = "bpm:idem:" + tid + ":" + uid + ":" + action + ":" + key.trim();
        Boolean acquired = redisTemplate.opsForValue().setIfAbsent(redisKey, "1", IDEMPOTENCY_TTL);
        if (Boolean.FALSE.equals(acquired)) {
            throw new ServiceException(429, "请勿重复提交，请求正在处理中");
        }
    }
}
