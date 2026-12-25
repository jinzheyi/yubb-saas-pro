package com.shengyu.module.platform.service.oauth2;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientCreateReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientPageReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientUpdateReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.TenantOAuth2ClientSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2ClientDO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformTenantOAuth2ClientDO;
import java.util.Collection;
import java.util.List;
import jakarta.validation.Valid;

/**
 * OAuth2.0 Client Service 接口
 *
 * 从功能上，和 JdbcClientDetailsService 的功能，提供客户端的操作
 *
 * @author 圣钰科技
 */
public interface PlatformOAuth2ClientService {

    /**
     * 创建 OAuth2 客户端
     *
     * @param createReqVO 创建信息
     * @return 编号
     */
    Long createOAuth2Client(@Valid OAuth2ClientCreateReqVO createReqVO);

    /**
     * 更新 OAuth2 客户端
     *
     * @param updateReqVO 更新信息
     */
    void updateOAuth2Client(@Valid OAuth2ClientUpdateReqVO updateReqVO);

    /**
     * 删除 OAuth2 客户端
     *
     * @param id 编号
     */
    void deleteOAuth2Client(Long id);

    /**
     * 获得 OAuth2 客户端
     *
     * @param id 编号
     * @return OAuth2 客户端
     */
    PlatformOAuth2ClientDO getOAuth2Client(Long id);

    /**
     * 获得 OAuth2 客户端，从缓存中
     *
     * @param clientId 客户端编号
     * @return OAuth2 客户端
     */
    PlatformOAuth2ClientDO getOAuth2ClientFromCache(String clientId);

    /**
     * 获得 OAuth2 客户端分页
     *
     * @param pageReqVO 分页查询
     * @return OAuth2 客户端分页
     */
    PageResult<PlatformOAuth2ClientDO> getOAuth2ClientPage(OAuth2ClientPageReqVO pageReqVO);

    /**
     * 从缓存中，校验客户端是否合法
     *
     * @return 客户端
     */
    default PlatformOAuth2ClientDO validOAuthClientFromCache(String clientId) {
        return validOAuthClientFromCache(clientId, null, null, null, null);
    }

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
    PlatformOAuth2ClientDO validOAuthClientFromCache(String clientId, String clientSecret,
                                                     String authorizedGrantType, Collection<String> scopes, String redirectUri);

    // ========== 租户级客户端（tenant_oauth2_client 覆盖 + 全局回退） ==========

    /**
     * 从缓存中，校验客户端是否合法（租户级）
     *
     * 解析顺序：租户覆盖配置（tenant_oauth2_client）→ 全局默认（platform_oauth2_client）
     *
     * @param tenantId 租户编号（null 表示无租户上下文，仅走全局）
     * @param clientId 客户端编号
     * @return 客户端
     */
    default PlatformOAuth2ClientDO validOAuthClientFromCache(Long tenantId, String clientId) {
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
     * @return 客户端
     */
    PlatformOAuth2ClientDO validOAuthClientFromCache(Long tenantId, String clientId, String clientSecret,
                                                     String authorizedGrantType, Collection<String> scopes, String redirectUri);

    /**
     * 获得租户级客户端覆盖配置，从缓存中
     *
     * @param tenantId 租户编号
     * @param clientId 客户端编号
     * @return 覆盖配置（不存在返回 null）
     */
    PlatformOAuth2ClientDO getTenantOAuth2ClientFromCache(Long tenantId, String clientId);

    /**
     * 保存租户级客户端覆盖配置（按 tenantId + clientId 存在则更新，否则新增）
     *
     * @param saveReqVO 保存信息
     * @return 编号
     */
    Long saveTenantOAuth2Client(@Valid TenantOAuth2ClientSaveReqVO saveReqVO);

    /**
     * 删除租户级客户端覆盖配置（删除后回退全局默认）
     *
     * @param id 编号
     */
    void deleteTenantOAuth2Client(Long id);

    /**
     * 删除指定租户的全部客户端覆盖配置（租户删除时联动清理）
     *
     * @param tenantId 租户编号
     */
    void deleteTenantOAuth2ClientsByTenantId(Long tenantId);

    /**
     * 获得租户的客户端覆盖配置列表
     *
     * @param tenantId 租户编号
     * @return 覆盖配置列表
     */
    List<PlatformTenantOAuth2ClientDO> getTenantOAuth2ClientListByTenantId(Long tenantId);

    /**
     * 获得租户级客户端覆盖配置
     *
     * @param id 编号
     * @return 覆盖配置
     */
    PlatformTenantOAuth2ClientDO getTenantOAuth2Client(Long id);

}
