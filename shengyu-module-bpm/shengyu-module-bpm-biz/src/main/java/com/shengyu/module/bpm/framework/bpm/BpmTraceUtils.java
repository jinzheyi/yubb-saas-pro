package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.common.util.monitor.TracerUtils;

/**
 * BPM 链路追踪工具（委托至 shengyu-common TracerUtils）
 */
public final class BpmTraceUtils {

    private static final String MDC_KEY = "bpmTraceId";
    private static final String PREFIX = "bpm-";

    private BpmTraceUtils() {
    }

    public static boolean isValid(String traceId) {
        return TracerUtils.isValidTraceId(traceId);
    }

    public static String currentTraceId() {
        return TracerUtils.getOrCreateTraceId(PREFIX, MDC_KEY);
    }

    public static void bind(String traceId) {
        TracerUtils.bindTraceId(traceId, MDC_KEY);
    }

    public static void clear() {
        TracerUtils.clearTraceId(MDC_KEY);
    }
}
