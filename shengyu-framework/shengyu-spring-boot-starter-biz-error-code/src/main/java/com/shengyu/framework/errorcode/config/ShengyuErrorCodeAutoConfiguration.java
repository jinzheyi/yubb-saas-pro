package com.shengyu.framework.errorcode.config;

import com.shengyu.framework.errorcode.core.generator.ErrorCodeAutoGenerator;
import com.shengyu.framework.errorcode.core.generator.ErrorCodeAutoGeneratorImpl;
import com.shengyu.framework.errorcode.core.loader.ErrorCodeLoader;
import com.shengyu.framework.errorcode.core.loader.ErrorCodeLoaderImpl;
import com.shengyu.framework.errorcode.core.registry.ErrorCodeRegistry;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 错误码配置类
 *
 * @author 圣钰科技
 */
@AutoConfiguration
@ConditionalOnProperty(prefix = "shengyu.error-code", value = "enable", matchIfMissing = true) // 允许使用 shengyu.error-code.enable=false 禁用访问日志
@ConditionalOnBean(ErrorCodeRegistry.class)
@EnableConfigurationProperties(ErrorCodeProperties.class)
@EnableScheduling // 开启调度任务的功能，因为 ErrorCodeRemoteLoader 通过定时刷新错误码
public class ShengyuErrorCodeAutoConfiguration {

    @Bean
    public ErrorCodeAutoGenerator errorCodeAutoGenerator(@Value("${spring.application.name}") String applicationName,
                                                         ErrorCodeProperties errorCodeProperties,
                                                         ErrorCodeRegistry errorCodeRegistry) {
        return new ErrorCodeAutoGeneratorImpl(applicationName, errorCodeProperties.getConstantsClassList(), errorCodeRegistry);
    }

    @Bean
    public ErrorCodeLoader errorCodeLoader(@Value("${spring.application.name}") String applicationName,
                                           ErrorCodeRegistry errorCodeRegistry) {
        return new ErrorCodeLoaderImpl(applicationName, errorCodeRegistry);
    }

}
