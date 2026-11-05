package com.shengyu.framework.security.core.token;

/**
 * 访问令牌验证端口。返回 {@code null} 表示令牌无效或不存在。
 */
public interface AccessTokenVerifier {

    AccessToken verify(String token);

}
