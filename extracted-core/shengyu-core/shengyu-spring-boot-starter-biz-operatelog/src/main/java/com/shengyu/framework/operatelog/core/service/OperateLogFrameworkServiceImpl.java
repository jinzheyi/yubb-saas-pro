package com.shengyu.framework.operatelog.core.service;

import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;

import java.util.List;

/**
 * 操作日志 Framework Service 实现类
 *
 * 基于 {@link OperateLogSink} 实现，记录操作日志。
 *
 * @author 圣钰科技
 */
@RequiredArgsConstructor
public class OperateLogFrameworkServiceImpl implements OperateLogFrameworkService {

    private final List<OperateLogSink> operateLogSinks;

    @Override
    @Async
    public void createOperateLog(OperateLog operateLog) {
        operateLogSinks.stream().filter(sink -> sink.supports(operateLog))
                .forEach(sink -> sink.append(operateLog));
    }

}
