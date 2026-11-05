package com.shengyu.framework.operatelog.config;

import com.shengyu.framework.operatelog.core.aop.OperateLogAspect;
import com.shengyu.framework.operatelog.core.service.OperateLogFrameworkService;
import com.shengyu.framework.operatelog.core.service.OperateLogFrameworkServiceImpl;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.context.annotation.Bean;

import java.util.List;
import com.shengyu.framework.operatelog.core.service.OperateLogSink;

@AutoConfiguration
public class ShengyuOperateLogAutoConfiguration {

    @Bean
    public OperateLogAspect operateLogAspect() {
        return new OperateLogAspect();
    }

    @Bean
    public OperateLogFrameworkService operateLogFrameworkService(List<OperateLogSink> operateLogSinks) {
        return new OperateLogFrameworkServiceImpl(operateLogSinks);
    }

}
