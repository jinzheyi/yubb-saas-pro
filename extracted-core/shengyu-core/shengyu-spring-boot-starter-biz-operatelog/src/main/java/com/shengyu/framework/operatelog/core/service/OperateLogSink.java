package com.shengyu.framework.operatelog.core.service;

/**
 * 操作日志的业务投递端口。
 */
public interface OperateLogSink {

    /**
     * 当前实现是否接收该日志。
     *
     * @param operateLog 操作日志
     * @return 是否接收
     */
    boolean supports(OperateLog operateLog);

    /**
     * 投递日志。
     *
     * @param operateLog 操作日志
     */
    void append(OperateLog operateLog);

}
