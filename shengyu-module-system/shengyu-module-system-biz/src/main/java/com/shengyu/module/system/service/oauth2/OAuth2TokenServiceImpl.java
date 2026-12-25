package com.shengyu.module.system.service.oauth2;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.IdUtil;
import cn.hutool.core.util.ObjectUtil;
import com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants;
import com.shengyu.framework.common.exception.util.ServiceExceptionUtil;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.date.DateUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.api.oauth2.PlatformOAuth2ClientApi;
import com.shengyu.module.platform.api.oauth2.dto.client.OAuth2ClientRespDTO;
import com.shengyu.module.system.controller.admin.oauth2.vo.token.OAuth2AccessTokenPageReqVO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2RefreshTokenDO;
import com.shengyu.module.system.dal.mysql.oauth2.OAuth2AccessTokenMapper;
import com.shengyu.module.system.dal.mysql.oauth2.OAuth2RefreshTokenMapper;
import com.shengyu.module.system.dal.redis.oauth2.OAuth2AccessTokenRedisDAO;
import com.shengyu.module.system.mq.producer.im.ImSessionRevokeProducer;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.shengyu.framework.websocket.core.mq.message.ImSessionRevokeMessage;

import jakarta.annotation.Resource;
import java.time.LocalDateTime;
import java.util.List;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0;
import static com.shengyu.framework.common.util.collection.CollectionUtils.convertSet;

/**
 * OAuth2.0 Token Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@MasterDS
public class OAuth2TokenServiceImpl implements OAuth2TokenService {

    @Resource
    private OAuth2AccessTokenMapper oauth2AccessTokenMapper;
    @Resource
    private OAuth2RefreshTokenMapper oauth2RefreshTokenMapper;

    @Resource
    private OAuth2AccessTokenRedisDAO oauth2AccessTokenRedisDAO;

    @Resource
    private PlatformOAuth2ClientApi auth2ClientApi;

    @Resource
    private ImSessionRevokeProducer imSessionRevokeProducer;

    @Override
    @Transactional
    public OAuth2AccessTokenDO createAccessToken(Long userId, Integer userType, String clientId, List<String> scopes) {
        // 租户级客户端解析：登录请求带租户上下文时优先取租户覆盖配置，未配置回退全局默认
        OAuth2ClientRespDTO clientRespDTO = auth2ClientApi.validOAuthClientFromCache(
                TenantContextHolder.getTenantId(), clientId);
        // 创建刷新令牌
        OAuth2RefreshTokenDO refreshTokenDO = createOAuth2RefreshToken(userId, userType, clientRespDTO, scopes);
        // 创建访问令牌
        return createOAuth2AccessToken(refreshTokenDO, clientRespDTO);
    }

    @Override
    public OAuth2AccessTokenDO refreshAccessToken(String refreshToken, String clientId) {
        // 查询访问令牌
        OAuth2RefreshTokenDO refreshTokenDO = oauth2RefreshTokenMapper.selectByRefreshToken(refreshToken);
        if (refreshTokenDO == null) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                ServiceExceptionUtil.getOrDefault("oauth.refresh_token.invalid", "Invalid refresh token"));
        }

        // 校验 Client 匹配（按 refreshToken 归属租户解析客户端配置，刷新请求可能不携带租户头）
        OAuth2ClientRespDTO clientRespDTO = auth2ClientApi.validOAuthClientFromCache(
                refreshTokenDO.getTenantId(), clientId);
        if (ObjectUtil.notEqual(clientId, refreshTokenDO.getClientId())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(),
                ServiceExceptionUtil.getOrDefault("oauth.refresh_token.client_mismatch", "Refresh token client ID is invalid"));
        }

        // 恢复 refreshToken 归属租户上下文，避免免 tenant-id 请求头刷新时写入 tenant_id = null
        if (refreshTokenDO.getTenantId() != null) {
            return TenantUtils.execute(refreshTokenDO.getTenantId(), () ->
                    replaceAccessTokenForRefresh(refreshToken, refreshTokenDO, clientRespDTO));
        }
        return replaceAccessTokenForRefresh(refreshToken, refreshTokenDO, clientRespDTO);
    }

    private OAuth2AccessTokenDO replaceAccessTokenForRefresh(String refreshToken,
                                                             OAuth2RefreshTokenDO refreshTokenDO,
                                                             OAuth2ClientRespDTO clientRespDTO) {
        // 移除相关的访问令牌
        List<OAuth2AccessTokenDO> accessTokenDOs = oauth2AccessTokenMapper.selectListByRefreshToken(refreshToken);
        if (CollUtil.isNotEmpty(accessTokenDOs)) {
            oauth2AccessTokenMapper.deleteByIds(convertSet(accessTokenDOs, OAuth2AccessTokenDO::getId));
            oauth2AccessTokenRedisDAO.deleteList(convertSet(accessTokenDOs, OAuth2AccessTokenDO::getAccessToken));
        }

        // 已过期的情况下，删除刷新令牌
        if (DateUtils.isExpired(refreshTokenDO.getExpiresTime())) {
            oauth2RefreshTokenMapper.deleteById(refreshTokenDO.getId());
            throw exception0(GlobalErrorCodeConstants.UNAUTHORIZED.getCode(),
                ServiceExceptionUtil.getOrDefault("oauth.refresh_token.expired", "Refresh token expired"));
        }

        // 创建访问令牌
        return createOAuth2AccessToken(refreshTokenDO, clientRespDTO);
    }

    @Override
    public OAuth2AccessTokenDO getAccessToken(String accessToken) {
        // 优先从 Redis 中获取
        OAuth2AccessTokenDO accessTokenDO = oauth2AccessTokenRedisDAO.get(accessToken);
        if (accessTokenDO != null) {
            return accessTokenDO;
        }

        // 获取不到，从 MySQL 中获取
        accessTokenDO = oauth2AccessTokenMapper.selectByAccessToken(accessToken);
        // 如果在 MySQL 存在，则往 Redis 中写入
        if (accessTokenDO != null && !DateUtils.isExpired(accessTokenDO.getExpiresTime())) {
            oauth2AccessTokenRedisDAO.set(accessTokenDO);
        }
        return accessTokenDO;
    }

    @Override
    public OAuth2AccessTokenDO checkAccessToken(String accessToken) {
        OAuth2AccessTokenDO accessTokenDO = getAccessToken(accessToken);
        if (accessTokenDO == null) {
            throw exception0(GlobalErrorCodeConstants.UNAUTHORIZED.getCode(),
                ServiceExceptionUtil.getOrDefault("oauth.access_token.not_found", "Access token not found"));
        }
        if (DateUtils.isExpired(accessTokenDO.getExpiresTime())) {
            throw exception0(GlobalErrorCodeConstants.UNAUTHORIZED.getCode(),
                ServiceExceptionUtil.getOrDefault("oauth.access_token.expired", "Access token expired"));
        }
        return accessTokenDO;
    }

    @Override
    public OAuth2AccessTokenDO removeAccessToken(String accessToken) {
        // 删除访问令牌
        OAuth2AccessTokenDO accessTokenDO = oauth2AccessTokenMapper.selectByAccessToken(accessToken);
        if (accessTokenDO == null) {
            return null;
        }
        oauth2AccessTokenMapper.deleteById(accessTokenDO.getId());
        oauth2AccessTokenRedisDAO.delete(accessToken);
        // 删除刷新令牌
        oauth2RefreshTokenMapper.deleteByRefreshToken(accessTokenDO.getRefreshToken());

        // 通知 IM 网关撤销会话
        ImSessionRevokeMessage revokeMessage = new ImSessionRevokeMessage()
            .setUserId(accessTokenDO.getUserId())
            .setUserType(accessTokenDO.getUserType())
            .setTenantId(accessTokenDO.getTenantId())
            .setClientId(accessTokenDO.getClientId())
            .setAccessToken(accessToken)
            .setAction("REVOKED")
            .setReason("Token 被撤销");
        imSessionRevokeProducer.send(revokeMessage);
        return accessTokenDO;
    }

    @Override
    public void removeAccessToken(Long userId, Integer userType) {
        List<OAuth2AccessTokenDO> accessTokens = oauth2AccessTokenMapper.selectListByUserIdAndUserType(userId, userType);
        if (CollUtil.isEmpty(accessTokens)) {
            return;
        }
        accessTokens.forEach(accessToken -> {
            // 删除访问令牌
            oauth2AccessTokenMapper.deleteById(accessToken.getId());
            oauth2AccessTokenRedisDAO.delete(accessToken.getAccessToken());
            // 删除刷新令牌
            oauth2RefreshTokenMapper.deleteByRefreshToken(accessToken.getRefreshToken());
        });

        // 通知 IM 网关撤销会话
        ImSessionRevokeMessage revokeMessage = new ImSessionRevokeMessage()
            .setUserId(userId)
            .setUserType(userType)
            .setTenantId(TenantContextHolder.getTenantId())
            .setAction("REVOKED")
            .setReason("用户 Token 被批量撤销");
        imSessionRevokeProducer.send(revokeMessage);
    }

    @Override
    public PageResult<OAuth2AccessTokenDO> getAccessTokenPage(OAuth2AccessTokenPageReqVO reqVO) {
        return oauth2AccessTokenMapper.selectPage(reqVO);
    }

    private OAuth2AccessTokenDO createOAuth2AccessToken(OAuth2RefreshTokenDO refreshTokenDO, OAuth2ClientRespDTO clientRespDTO) {
        OAuth2AccessTokenDO accessTokenDO = new OAuth2AccessTokenDO().setAccessToken(generateAccessToken())
                .setUserId(refreshTokenDO.getUserId()).setUserType(refreshTokenDO.getUserType())
                .setClientId(clientRespDTO.getClientId()).setScopes(refreshTokenDO.getScopes())
                .setRefreshToken(refreshTokenDO.getRefreshToken())
                .setExpiresTime(LocalDateTime.now().plusSeconds(clientRespDTO.getAccessTokenValiditySeconds()));
        // 优先从 refreshToken 获取租户编号，避免 ThreadLocal 被污染时导致 tenantId 为 null
        // 可能关联的 issue：https://t.zsxq.com/JIi5G
        Long tenantId = refreshTokenDO.getTenantId();
        if (tenantId == null) {
            tenantId = TenantContextHolder.getTenantId();
        }
        accessTokenDO.setTenantId(tenantId);
        oauth2AccessTokenMapper.insert(accessTokenDO);
        // 记录到 Redis 中
        oauth2AccessTokenRedisDAO.set(accessTokenDO);
        return accessTokenDO;
    }

    private OAuth2RefreshTokenDO createOAuth2RefreshToken(Long userId, Integer userType, OAuth2ClientRespDTO clientRespDTO, List<String> scopes) {
        OAuth2RefreshTokenDO refreshToken = new OAuth2RefreshTokenDO().setRefreshToken(generateRefreshToken())
                .setUserId(userId).setUserType(userType)
                .setClientId(clientRespDTO.getClientId()).setScopes(scopes)
                .setExpiresTime(LocalDateTime.now().plusSeconds(clientRespDTO.getRefreshTokenValiditySeconds()));
        refreshToken.setTenantId(TenantContextHolder.getTenantId());
        oauth2RefreshTokenMapper.insert(refreshToken);
        return refreshToken;
    }

    private static String generateAccessToken() {
        return IdUtil.fastSimpleUUID();
    }

    private static String generateRefreshToken() {
        return IdUtil.fastSimpleUUID();
    }

}
