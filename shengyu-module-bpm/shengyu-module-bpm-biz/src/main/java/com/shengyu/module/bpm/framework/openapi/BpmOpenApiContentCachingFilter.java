package com.shengyu.module.bpm.framework.openapi;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.Ordered;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingRequestWrapper;

import java.io.IOException;

/**
 * 为 {@code /open-api/bpm/*} 注册请求体缓存包装器，确保控制器在 {@code @RequestBody}
 * 消费输入流后仍可通过 {@link ContentCachingRequestWrapper#getContentAsByteArray()} 读取原始请求体进行 HMAC 验签。
 */
@Configuration(proxyBeanMethods = false)
public class BpmOpenApiContentCachingFilter {

    @Bean
    public FilterRegistrationBean<OncePerRequestFilter> bpmOpenApiBodyCachingFilter() {
        FilterRegistrationBean<OncePerRequestFilter> registration = new FilterRegistrationBean<>();
        registration.setFilter(new OncePerRequestFilter() {
            @Override
            protected void doFilterInternal(HttpServletRequest request,
                                            HttpServletResponse response,
                                            FilterChain filterChain) throws ServletException, IOException {
                HttpServletRequest wrapped = request instanceof ContentCachingRequestWrapper
                        ? request
                        : new ContentCachingRequestWrapper(request, 1024 * 1024);
                filterChain.doFilter(wrapped, response);
            }
        });
        registration.addUrlPatterns("/open-api/bpm/*");
        registration.setOrder(Ordered.HIGHEST_PRECEDENCE + 20);
        return registration;
    }
}
