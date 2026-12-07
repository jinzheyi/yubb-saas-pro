package com.shengyu.module.system.framework.security.transport;

import com.shengyu.framework.common.enums.WebFilterOrderEnum;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.core.StringRedisTemplate;

/**
 * 全链路传输安全自动配置
 */
@Configuration(proxyBeanMethods = false)
@EnableConfigurationProperties(TransportSecurityProperties.class)
public class TransportSecurityConfiguration {

    @Bean
    public ApiSecurityKeyService apiSecurityKeyService(
            TransportSecurityProperties properties,
            @Autowired(required = false) StringRedisTemplate redisTemplate) {
        return new ApiSecurityKeyService(properties, redisTemplate);
    }

    @Bean
    public FilterRegistrationBean<ApiSecurityTransportFilter> apiSecurityTransportFilter(
            TransportSecurityProperties properties,
            ApiSecurityKeyService keyService) {
        FilterRegistrationBean<ApiSecurityTransportFilter> bean = new FilterRegistrationBean<>();
        bean.setFilter(new ApiSecurityTransportFilter(properties, keyService));
        // 位于 CORS 之后、RequestBodyCacheFilter 之前，保证后续日志/XSS/Controller 读取到已解密明文
        bean.setOrder(WebFilterOrderEnum.REQUEST_BODY_CACHE_FILTER - 1);
        return bean;
    }

}
