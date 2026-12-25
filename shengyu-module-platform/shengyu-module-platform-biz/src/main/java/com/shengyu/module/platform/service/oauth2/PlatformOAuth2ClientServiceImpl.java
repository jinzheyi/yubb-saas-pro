package com.shengyu.module.platform.service.oauth2;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_AUTHORIZED_GRANT_TYPE_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_CLIENT_SECRET_ERROR;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_DISABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_REDIRECT_URI_NOT_MATCH;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_REFRESH_LT_ACCESS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.OAUTH2_CLIENT_SCOPE_OVER;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.ObjectUtil;
import cn.hutool.core.util.StrUtil;
import cn.hutool.extra.spring.SpringUtil;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.common.util.string.StrUtils;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientCreateReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientPageReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.OAuth2ClientUpdateReqVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.TenantOAuth2ClientSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2ClientDO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformTenantOAuth2ClientDO;
import com.shengyu.module.platform.dal.mysql.oauth2.OAuth2ClientMapper;
import com.shengyu.module.platform.dal.mysql.oauth2.PlatformTenantOAuth2ClientMapper;
import com.shengyu.module.platform.dal.redis.RedisKeyConstants;
import com.google.common.annotations.VisibleForTesting;
import java.net.URI;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.cache.annotation.Caching;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

import static com.shengyu.framework.common.enums.oauth2.OAuth2ClientConstants.CLIENT_ID_TENANT;
import static com.shengyu.framework.common.enums.oauth2.OAuth2ClientConstants.CLIENT_ID_TENANT_IM_UNIAPPX;

/**
 * OAuth2.0 Client Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
@Slf4j
public class PlatformOAuth2ClientServiceImpl implements PlatformOAuth2ClientService {

    @Resource
    private OAuth2ClientMapper oauth2ClientMapper;

    @Override
    public Long createOAuth2Client(OAuth2ClientCreateReqVO createReqVO) {
        validateClientIdExists(null, createReqVO.getClientId());
        // 插入
        PlatformOAuth2ClientDO oauth2Client = BeanUtils.toBean(createReqVO, PlatformOAuth2ClientDO.class);
        oauth2ClientMapper.insert(oauth2Client);
        return oauth2Client.getId();
    }

    @Override
    @Caching(evict = {
        @CacheEvict(cacheNames = RedisKeyConstants.OAUTH_CLIENT,
            allEntries = true), // allEntries 清空所有缓存，因为可能修改到 clientId 字段，不好清理
        @CacheEvict(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT,
            allEntries = true) // 租户覆盖配置与全局配置合并缓存，全局变更需联动失效
    })
    public void updateOAuth2Client(OAuth2ClientUpdateReqVO updateReqVO) {
        // 校验存在
        validateOAuth2ClientExists(updateReqVO.getId());
        // 校验 Client 未被占用
        validateClientIdExists(updateReqVO.getId(), updateReqVO.getClientId());

        // 更新
        PlatformOAuth2ClientDO updateObj = BeanUtils.toBean(updateReqVO, PlatformOAuth2ClientDO.class);
        oauth2ClientMapper.updateById(updateObj);
    }

    @Override
    @Caching(evict = {
        @CacheEvict(cacheNames = RedisKeyConstants.OAUTH_CLIENT,
            allEntries = true), // allEntries 清空所有缓存，因为 id 不是直接的缓存 key，不好清理
        @CacheEvict(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT, allEntries = true)
    })
    public void deleteOAuth2Client(Long id) {
        // 校验存在
        validateOAuth2ClientExists(id);
        // 删除
        oauth2ClientMapper.deleteById(id);
    }

    private void validateOAuth2ClientExists(Long id) {
        if (oauth2ClientMapper.selectById(id) == null) {
            throw exception(OAUTH2_CLIENT_NOT_EXISTS);
        }
    }

    @VisibleForTesting
    void validateClientIdExists(Long id, String clientId) {
        PlatformOAuth2ClientDO client = oauth2ClientMapper.selectByClientId(clientId);
        if (client == null) {
            return;
        }
        // 如果 id 为空，说明不用比较是否为相同 id 的客户端
        if (id == null) {
            throw exception(OAUTH2_CLIENT_EXISTS);
        }
        if (!client.getId().equals(id)) {
            throw exception(OAUTH2_CLIENT_EXISTS);
        }
    }

    @Override
    public PlatformOAuth2ClientDO getOAuth2Client(Long id) {
        return oauth2ClientMapper.selectById(id);
    }

    @Override
    @Cacheable(cacheNames = RedisKeyConstants.OAUTH_CLIENT, key = "#clientId",
        unless = "#result == null")
    public PlatformOAuth2ClientDO getOAuth2ClientFromCache(String clientId) {
        return oauth2ClientMapper.selectByClientId(clientId);
    }

    // ========== 租户级客户端（覆盖 + 全局回退） ==========

    @Resource
    private PlatformTenantOAuth2ClientMapper tenantOAuth2ClientMapper;

    /**
     * 租户级允许覆盖的 clientId 白名单（由服务端按终端推断，客户端不传）
     */
    private static final List<String> TENANT_OVERRIDE_CLIENT_IDS = Arrays.asList(
        CLIENT_ID_TENANT,
        CLIENT_ID_TENANT_IM_UNIAPPX);

    @Override
    public PlatformOAuth2ClientDO validOAuthClientFromCache(Long tenantId, String clientId, String clientSecret,
        String authorizedGrantType, Collection<String> scopes, String redirectUri) {
        // 解析生效配置：租户覆盖优先，未配置或被停用时回退全局默认（default-allow，存量租户零迁移）
        PlatformOAuth2ClientDO client = resolveClient(tenantId, clientId);
        return validateClient(client, clientSecret, authorizedGrantType, scopes, redirectUri);
    }

    /**
     * 解析生效的客户端配置
     *
     * 解析顺序：租户覆盖（tenant_oauth2_client）→ 全局默认（platform_oauth2_client）。
     * 租户覆盖被停用时不静默回退全局，保持“终端级停用”的明确语义（校验阶段抛 DISABLE）。
     */
    private PlatformOAuth2ClientDO resolveClient(Long tenantId, String clientId) {
        if (tenantId != null) {
            PlatformOAuth2ClientDO tenantClient = getSelf().getTenantOAuth2ClientFromCache(tenantId, clientId);
            if (tenantClient != null) {
                return tenantClient;
            }
        }
        return getSelf().getOAuth2ClientFromCache(clientId);
    }

    /**
     * 校验客户端状态、密钥、授权方式、授权范围与回调地址
     */
    private PlatformOAuth2ClientDO validateClient(PlatformOAuth2ClientDO client, String clientSecret,
        String authorizedGrantType, Collection<String> scopes, String redirectUri) {
        // 校验客户端存在、且开启
        if (client == null) {
            throw exception(OAUTH2_CLIENT_NOT_EXISTS);
        }
        if (ObjectUtil.notEqual(client.getStatus(), CommonStatusEnum.ENABLE.getStatus())) {
            throw exception(OAUTH2_CLIENT_DISABLE);
        }

        // 校验客户端密钥
        if (StrUtil.isNotEmpty(clientSecret) && ObjectUtil.notEqual(client.getSecret(),
            clientSecret)) {
            throw exception(OAUTH2_CLIENT_CLIENT_SECRET_ERROR);
        }
        // 校验授权方式
        if (StrUtil.isNotEmpty(authorizedGrantType) && !CollUtil.contains(
            client.getAuthorizedGrantTypes(), authorizedGrantType)) {
            throw exception(OAUTH2_CLIENT_AUTHORIZED_GRANT_TYPE_NOT_EXISTS);
        }
        // 校验授权范围
        if (CollUtil.isNotEmpty(scopes) && !CollUtil.containsAll(client.getScopes(), scopes)) {
            throw exception(OAUTH2_CLIENT_SCOPE_OVER);
        }
        // 校验回调地址（精确比对协议、主机、端口与路径前缀，防止 https://example.com.evil.com 类开放重定向绕过）
        if (StrUtil.isNotEmpty(redirectUri) && !isRedirectUriMatched(redirectUri, client.getRedirectUris())) {
            throw exception(OAUTH2_CLIENT_REDIRECT_URI_NOT_MATCH, redirectUri);
        }
        return client;
    }

    @Override
    public PageResult<PlatformOAuth2ClientDO> getOAuth2ClientPage(OAuth2ClientPageReqVO pageReqVO) {
        return oauth2ClientMapper.selectPage(pageReqVO);
    }

    @Override
    public PlatformOAuth2ClientDO validOAuthClientFromCache(String clientId, String clientSecret,
        String authorizedGrantType, Collection<String> scopes, String redirectUri) {
        // 全局口径：无租户上下文，直接走全局配置
        PlatformOAuth2ClientDO client = getSelf().getOAuth2ClientFromCache(clientId);
        return validateClient(client, clientSecret, authorizedGrantType, scopes, redirectUri);
    }

    private boolean isRedirectUriMatched(String redirectUri, Collection<String> allowedUris) {
        if (CollUtil.isEmpty(allowedUris)) {
            return false;
        }
        URI target;
        try {
            target = URI.create(redirectUri);
        } catch (Exception e) {
            return false;
        }
        for (String allowed : allowedUris) {
            if (StrUtil.equals(redirectUri, allowed)) {
                return true;
            }
            try {
                URI base = URI.create(allowed);
                if (!StrUtil.equalsIgnoreCase(target.getScheme(), base.getScheme())
                        || !StrUtil.equalsIgnoreCase(target.getHost(), base.getHost())
                        || target.getPort() != base.getPort()) {
                    continue;
                }
                String basePath = StrUtil.nullToDefault(base.getPath(), "");
                String targetPath = StrUtil.nullToDefault(target.getPath(), "");
                if (StrUtil.isEmpty(basePath) || "/".equals(basePath)
                        || targetPath.equals(basePath)
                        || targetPath.startsWith(basePath.endsWith("/") ? basePath : basePath + "/")) {
                    return true;
                }
            } catch (Exception ignored) {
                // ignore malformed base URI
            }
        }
        return false;
    }

    // ========== 租户级覆盖配置 CRUD ==========

    @Override
    @Cacheable(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT, key = "#tenantId + ':' + #clientId",
        unless = "#result == null")
    public PlatformOAuth2ClientDO getTenantOAuth2ClientFromCache(Long tenantId, String clientId) {
        PlatformTenantOAuth2ClientDO tenantClient =
            tenantOAuth2ClientMapper.selectByTenantIdAndClientId(tenantId, clientId);
        if (tenantClient == null) {
            return null;
        }
        return mergeTenantClient(tenantClient);
    }

    /**
     * 将租户覆盖配置合并到全局配置上，返回生效的客户端对象
     *
     * 授权类型 / 授权范围 / 自动授权 Scope 等继承全局，避免覆盖后收窄导致误拒
     */
    private PlatformOAuth2ClientDO mergeTenantClient(PlatformTenantOAuth2ClientDO tenantClient) {
        PlatformOAuth2ClientDO global = oauth2ClientMapper.selectByClientId(tenantClient.getClientId());
        if (global == null) {
            // 全局客户端被删除但租户覆盖仍在：合并结果缺少授权类型/范围，所有校验都会拒绝，需尽快清理
            log.warn("[mergeTenantClient] 全局客户端({}) 已不存在，租户({}) 的覆盖配置将无法通过校验",
                tenantClient.getClientId(), tenantClient.getTenantId());
        }
        PlatformOAuth2ClientDO client = global != null
            ? BeanUtils.toBean(global, PlatformOAuth2ClientDO.class) : new PlatformOAuth2ClientDO();
        // 生效 id 置空，避免外部误持全局记录的 id 操作
        client.setId(null);
        client.setClientId(tenantClient.getClientId());
        if (StrUtil.isNotBlank(tenantClient.getName())) {
            client.setName(tenantClient.getName());
        }
        if (StrUtil.isNotBlank(tenantClient.getSecret())) {
            client.setSecret(tenantClient.getSecret());
        }
        client.setStatus(tenantClient.getStatus());
        client.setAccessTokenValiditySeconds(tenantClient.getAccessTokenValiditySeconds());
        client.setRefreshTokenValiditySeconds(tenantClient.getRefreshTokenValiditySeconds());
        if (CollUtil.isNotEmpty(tenantClient.getRedirectUris())) {
            client.setRedirectUris(tenantClient.getRedirectUris());
        }
        return client;
    }

    @Override
    @CacheEvict(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT, allEntries = true) // 覆盖配置量小，直接全清保证一致性
    public Long saveTenantOAuth2Client(TenantOAuth2ClientSaveReqVO saveReqVO) {
        // clientId 必须在白名单内（服务端按终端推断，客户端不传）
        if (!TENANT_OVERRIDE_CLIENT_IDS.contains(saveReqVO.getClientId())) {
            throw exception(OAUTH2_CLIENT_NOT_EXISTS, saveReqVO.getClientId());
        }
        // 全局客户端必须存在
        if (oauth2ClientMapper.selectByClientId(saveReqVO.getClientId()) == null) {
            throw exception(OAUTH2_CLIENT_NOT_EXISTS);
        }
        // 业务约束：Refresh Token 有效期必须大于 Access Token 有效期，否则令牌续期窗口无效
        if (saveReqVO.getRefreshTokenValiditySeconds() <= saveReqVO.getAccessTokenValiditySeconds()) {
            throw exception(OAUTH2_CLIENT_REFRESH_LT_ACCESS);
        }
        // 同租户同终端只允许一条覆盖配置
        PlatformTenantOAuth2ClientDO exist = tenantOAuth2ClientMapper
            .selectByTenantIdAndClientId(saveReqVO.getTenantId(), saveReqVO.getClientId());
        if (exist != null && ObjectUtil.notEqual(exist.getId(), saveReqVO.getId())) {
            throw exception(OAUTH2_CLIENT_EXISTS);
        }
        if (saveReqVO.getId() != null) {
            validateTenantOAuth2ClientExists(saveReqVO.getId());
        }
        // 归一化“清空 = 沿用全局”的语义字段
        String secret = StrUtil.trimToNull(saveReqVO.getSecret());
        String name = StrUtil.trimToNull(saveReqVO.getName());
        List<String> redirectUris = CollUtil.isNotEmpty(saveReqVO.getRedirectUris())
            ? saveReqVO.getRedirectUris() : null;
        if (saveReqVO.getId() == null) {
            PlatformTenantOAuth2ClientDO saveObj = BeanUtils.toBean(saveReqVO, PlatformTenantOAuth2ClientDO.class);
            saveObj.setSecret(secret);
            saveObj.setName(name);
            saveObj.setRedirectUris(redirectUris);
            tenantOAuth2ClientMapper.insert(saveObj);
            return saveObj.getId();
        }
        // 更新必须显式 set 语义字段：updateById 会跳过 null 字段，导致“清空回退全局”保存后不生效。
        // 语义字段仅通过 wrapper 携带（避免与实体部分产生重复 SET 列），其余字段走实体以触发自动填充。
        PlatformTenantOAuth2ClientDO updateObj = BeanUtils.toBean(saveReqVO, PlatformTenantOAuth2ClientDO.class);
        updateObj.setSecret(null);
        updateObj.setName(null);
        updateObj.setRedirectUris(null);
        LambdaUpdateWrapper<PlatformTenantOAuth2ClientDO> updateWrapper =
            new LambdaUpdateWrapper<PlatformTenantOAuth2ClientDO>()
                .eq(PlatformTenantOAuth2ClientDO::getId, saveReqVO.getId())
                .set(PlatformTenantOAuth2ClientDO::getSecret, secret)
                .set(PlatformTenantOAuth2ClientDO::getName, name)
                .set(PlatformTenantOAuth2ClientDO::getRedirectUris, redirectUris);
        tenantOAuth2ClientMapper.update(updateObj, updateWrapper);
        return saveReqVO.getId();
    }

    @Override
    @CacheEvict(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT, allEntries = true)
    public void deleteTenantOAuth2Client(Long id) {
        // 校验存在
        validateTenantOAuth2ClientExists(id);
        // 删除（删除后自动回退全局默认配置）
        tenantOAuth2ClientMapper.deleteById(id);
    }

    @Override
    @CacheEvict(cacheNames = RedisKeyConstants.TENANT_OAUTH_CLIENT, allEntries = true)
    public void deleteTenantOAuth2ClientsByTenantId(Long tenantId) {
        tenantOAuth2ClientMapper.deleteByTenantId(tenantId);
    }

    @Override
    public List<PlatformTenantOAuth2ClientDO> getTenantOAuth2ClientListByTenantId(Long tenantId) {
        return tenantOAuth2ClientMapper.selectListByTenantId(tenantId);
    }

    @Override
    public PlatformTenantOAuth2ClientDO getTenantOAuth2Client(Long id) {
        return tenantOAuth2ClientMapper.selectById(id);
    }

    private void validateTenantOAuth2ClientExists(Long id) {
        if (tenantOAuth2ClientMapper.selectById(id) == null) {
            throw exception(OAUTH2_CLIENT_NOT_EXISTS);
        }
    }

    /**
     * 获得自身的代理对象，解决 AOP 生效问题
     *
     * @return 自己
     */
    private PlatformOAuth2ClientServiceImpl getSelf() {
        return SpringUtil.getBean(getClass());
    }

}
