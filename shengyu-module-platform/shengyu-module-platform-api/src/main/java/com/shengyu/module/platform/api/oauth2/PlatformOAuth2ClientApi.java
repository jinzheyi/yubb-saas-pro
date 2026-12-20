package com.shengyu.module.platform.api.oauth2;

import com.shengyu.module.platform.api.oauth2.dto.client.OAuth2ClientRespDTO;

import java.util.Collection;

/**
 * @Description OAuth2Clien api 接口
 * @Author zhusy
 * @Date 2023/4/25 11:14
 * @Version 1.0
 **/
public interface PlatformOAuth2ClientApi {

    /**
     * 根据客户端类型查询客户端信息
     * @param clientId 客户端类型
     * @return 客户端信息
     */
    OAuth2ClientRespDTO validOAuthClientFromCache(String clientId);

    /**
     * 从缓存中，校验客户端是否合法
     *
     * 非空时，进行校验
     *
     * @param clientId 客户端编号
     * @param clientSecret 客户端密钥
     * @param authorizedGrantType 授权方式
     * @param scopes 授权范围
     * @param redirectUri 重定向地址
     * @return 客户端
     */
    OAuth2ClientRespDTO validOAuthClientFromCache(String clientId, String clientSecret,
                                                     String authorizedGrantType, Collection<String> scopes, String redirectUri);

    /**
     * 根据租户 + 客户端编号查询生效的客户端信息（租户级）
     *
     * 解析顺序：租户覆盖配置（tenant_oauth2_client）→ 全局默认（platform_oauth2_client）
     *
     * @param tenantId 租户编号（null 表示无租户上下文，仅走全局）
     * @param clientId 客户端编号
     * @return 生效的客户端信息
     */
    default OAuth2ClientRespDTO validOAuthClientFromCache(Long tenantId, String clientId) {
        return validOAuthClientFromCache(tenantId, clientId, null, null, null, null);
    }

    /**
     * 从缓存中，校验客户端是否合法（租户级，带完整校验参数）
     *
     * 非空时，进行校验
     *
     * @param tenantId 租户编号（null 表示无租户上下文，仅走全局）
     * @param clientId 客户端编号
     * @param clientSecret 客户端密钥
     * @param authorizedGrantType 授权方式
     * @param scopes 授权范围
     * @param redirectUri 重定向地址
     * @return 生效的客户端信息
     */
    OAuth2ClientRespDTO validOAuthClientFromCache(Long tenantId, String clientId, String clientSecret,
                                                  String authorizedGrantType, Collection<String> scopes, String redirectUri);

}
