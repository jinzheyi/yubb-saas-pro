package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.util.monitor.TracerUtils;
import org.slf4j.MDC;

import java.util.UUID;

/**
 * BPM 链路追踪工具：
 * 优先复用 SkyWalking TraceId；定时任务/异步线程无链路上下文时生成短 traceId 并写入 MDC，
 * 保证「实例 → 任务 → 触发器 → 审计」可以通过同一个 traceId 串联排查。
 */
public final class BpmTraceUtils {

    private static final String MDC_KEY = "bpmTraceId";
    private static final String PREFIX = "bpm-";

    private BpmTraceUtils() {
    }

    /**
     * 判断 traceId 是否有效（SkyWalking 无上下文时会返回 "N/A" / "Ignored_Trace" / "-1"）
     */
    public static boolean isValid(String traceId) {
        return StrUtil.isNotBlank(traceId)
                && !"N/A".equalsIgnoreCase(traceId)
                && !"Ignored_Trace".equalsIgnoreCase(traceId)
                && !"-1".equals(traceId);
    }

    /**
     * 获取当前链路 traceId；无有效链路时生成一个并缓存到 MDC（同一线程后续复用，避免同一操作产生多个 traceId）
     */
    public static String currentTraceId() {
        try {
            String traceId = TracerUtils.getTraceId();
            if (isValid(traceId)) {
                return traceId;
            }
        } catch (Throwable ignored) {
            // SkyWalking agent 不可用时忽略
        }
        String cached = MDC.get(MDC_KEY);
        if (isValid(cached)) {
            return cached;
        }
        String generated = PREFIX + Long.toString(System.currentTimeMillis(), 36)
                + "-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8);
        MDC.put(MDC_KEY, generated);
        return generated;
    }

    /**
     * 使用指定 traceId 绑定到当前线程（重试/补偿场景保留原始 traceId）
     */
    public static void bind(String traceId) {
        if (isValid(traceId)) {
            MDC.put(MDC_KEY, traceId);
        }
    }

    /**
     * 清理当前线程绑定的 traceId，避免线程池复用导致串链
     */
    public static void clear() {
        MDC.remove(MDC_KEY);
    }
}
