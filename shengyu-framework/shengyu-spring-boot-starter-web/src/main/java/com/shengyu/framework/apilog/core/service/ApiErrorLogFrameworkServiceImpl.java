package com.shengyu.framework.apilog.core.service;

import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;

/**
 * API 错误日志 Framework Service 实现类
 *
 * 基于 {@link ApiErrorLogSink} 记录错误日志。
 *
 * @author 圣钰科技
 */
@RequiredArgsConstructor
public class ApiErrorLogFrameworkServiceImpl implements ApiErrorLogFrameworkService {

    private final ApiErrorLogSink apiErrorLogSink;

    @Override
    @Async
    public void createApiErrorLog(ApiErrorLog apiErrorLog) {
        apiErrorLogSink.append(apiErrorLog);
    }

}
