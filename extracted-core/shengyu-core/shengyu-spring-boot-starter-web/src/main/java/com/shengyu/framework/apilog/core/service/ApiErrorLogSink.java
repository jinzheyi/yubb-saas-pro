package com.shengyu.framework.apilog.core.service;

/**
 * API 异常日志的外部落库/投递端口。
 *
 * <p>实现由业务工程提供，避免核心 starter 反向依赖 infra 等业务模块。</p>
 */
@FunctionalInterface
public interface ApiErrorLogSink {

    /**
     * 接收一条异常日志。
     *
     * @param errorLog 异常日志
     */
    void append(ApiErrorLog errorLog);

}
