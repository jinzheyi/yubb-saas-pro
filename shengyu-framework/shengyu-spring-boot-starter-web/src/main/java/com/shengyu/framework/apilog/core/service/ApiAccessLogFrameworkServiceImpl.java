package com.shengyu.framework.apilog.core.service;

import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;

/**
 * API 访问日志 Framework Service 实现类
 *
 * 基于 {@link ApiAccessLogSink} 记录访问日志。
 *
 * @author 圣钰科技
 */
@RequiredArgsConstructor
public class ApiAccessLogFrameworkServiceImpl implements ApiAccessLogFrameworkService {

    private final ApiAccessLogSink apiAccessLogSink;

    @Override
    @Async
    public void createApiAccessLog(ApiAccessLog apiAccessLog) {
        apiAccessLogSink.append(apiAccessLog);
    }

}
