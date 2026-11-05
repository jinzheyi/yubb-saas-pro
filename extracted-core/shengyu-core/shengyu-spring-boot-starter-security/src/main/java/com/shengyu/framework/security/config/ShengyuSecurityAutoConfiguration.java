package com.shengyu.framework.security.config;

import com.shengyu.framework.security.core.context.TransmittableThreadLocalSecurityContextHolderStrategy;
import com.shengyu.framework.security.core.filter.PlatformTokenAuthenticationFilter;
import com.shengyu.framework.security.core.filter.TokenAuthenticationFilter;
import com.shengyu.framework.security.core.handler.AccessDeniedHandlerImpl;
import com.shengyu.framework.security.core.handler.AuthenticationEntryPointImpl;
import com.shengyu.framework.security.core.service.PlatformSecurityFrameworkServiceImpl;
import com.shengyu.framework.security.core.service.PlatformPermissionChecker;
import com.shengyu.framework.security.core.service.PluginAccessChecker;
import com.shengyu.framework.security.core.service.SecurityFrameworkService;
import com.shengyu.framework.security.core.service.SecurityFrameworkServiceImpl;
import com.shengyu.framework.security.core.service.SystemPermissionChecker;
import com.shengyu.framework.security.core.token.AccessTokenVerifier;
import com.shengyu.framework.security.core.token.PlatformAccessTokenVerifier;
import com.shengyu.framework.web.config.WebProperties;
import com.shengyu.framework.web.core.handler.GlobalExceptionHandler;
import org.springframework.beans.factory.config.MethodInvokingFactoryBean;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.boot.autoconfigure.AutoConfigureOrder;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.access.AccessDeniedHandler;

import javax.annotation.Resource;

/**
 * Spring Security 自动配置类，主要用于相关组件的配置
 *
 * 注意，不能和 {@link ShengyuWebSecurityConfigurerAdapter} 用一个，原因是会导致初始化报错。
 * 参见 https://stackoverflow.com/questions/53847050/spring-boot-delegatebuilder-cannot-be-null-on-autowiring-authenticationmanager 文档。
 *
 * @author 圣钰科技
 */
@AutoConfiguration
@AutoConfigureOrder(-1) // 目的：先于 Spring Security 自动配置，避免一键改包后，org.* 基础包无法生效
@EnableConfigurationProperties(SecurityProperties.class)
public class ShengyuSecurityAutoConfiguration {

    @Resource
    private SecurityProperties securityProperties;

    /**
     * 认证失败处理类 Bean
     */
    @Bean
    public AuthenticationEntryPoint authenticationEntryPoint() {
        return new AuthenticationEntryPointImpl();
    }

    /**
     * 权限不够处理器 Bean
     */
    @Bean
    public AccessDeniedHandler accessDeniedHandler() {
        return new AccessDeniedHandlerImpl();
    }

    /**
     * Spring Security 加密器
     * 考虑到安全性，这里采用 BCryptPasswordEncoder 加密器
     *
     * @see <a href="http://stackabuse.com/password-encoding-with-spring-security/">Password Encoding with Spring Security</a>
     */
    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder(securityProperties.getPasswordEncoderLength());
    }

    /**
     * Token 认证过滤器 Bean
     */
    @Bean
    public TokenAuthenticationFilter authenticationTokenFilter(WebProperties webProperties, GlobalExceptionHandler globalExceptionHandler,
                                                               AccessTokenVerifier accessTokenVerifier) {
        return new TokenAuthenticationFilter(webProperties, securityProperties, globalExceptionHandler, accessTokenVerifier);
    }

    @Bean
    public PlatformTokenAuthenticationFilter platformAuthenticationFilter(WebProperties webProperties, GlobalExceptionHandler globalExceptionHandler,
                                                                          PlatformAccessTokenVerifier accessTokenVerifier) {
        return new PlatformTokenAuthenticationFilter(webProperties, securityProperties, globalExceptionHandler, accessTokenVerifier);
    }

    @Bean("ss") // 使用 Spring Security 的缩写，方便使用
    public SecurityFrameworkService securityFrameworkService(SystemPermissionChecker permissionChecker, PluginAccessChecker pluginAccessChecker) {
        return new SecurityFrameworkServiceImpl(permissionChecker, pluginAccessChecker);
    }

    @Bean("ps")
    public SecurityFrameworkService securityFrameworkService(PlatformPermissionChecker permissionChecker) {
        return new PlatformSecurityFrameworkServiceImpl(permissionChecker);
    }

    /**
     * 声明调用 {@link SecurityContextHolder#setStrategyName(String)} 方法，
     * 设置使用 {@link TransmittableThreadLocalSecurityContextHolderStrategy} 作为 Security 的上下文策略
     */
    @Bean
    public MethodInvokingFactoryBean securityContextHolderMethodInvokingFactoryBean() {
        MethodInvokingFactoryBean methodInvokingFactoryBean = new MethodInvokingFactoryBean();
        methodInvokingFactoryBean.setTargetClass(SecurityContextHolder.class);
        methodInvokingFactoryBean.setTargetMethod("setStrategyName");
        methodInvokingFactoryBean.setArguments(TransmittableThreadLocalSecurityContextHolderStrategy.class.getName());
        return methodInvokingFactoryBean;
    }

}
