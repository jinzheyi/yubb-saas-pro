package com.shengyu.framework.apilog.core.service;

/**
 * API 访问日志的外部落库/投递端口。
 *
 * <p>核心 Web starter 只依赖此接口，不依赖任何具体业务模块。业务工程可按自己的存储、消息队列
 * 或观测平台实现该接口。</p>
 */
@FunctionalInterface
public interface ApiAccessLogSink {

    /**
     * 接收一条访问日志。
     *
     * @param accessLog 访问日志
     */
    void append(ApiAccessLog accessLog);

}
