package com.shengyu.framework.security.core.token;

/**
 * 平台入口使用的访问令牌验证端口。
 */
public interface PlatformAccessTokenVerifier {

    AccessToken verify(String token);

}

