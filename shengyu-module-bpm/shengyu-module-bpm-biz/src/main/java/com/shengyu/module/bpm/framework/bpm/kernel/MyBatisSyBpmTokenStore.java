package com.shengyu.module.bpm.framework.bpm.kernel;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.bpm.kernel.SyBpmExecutionToken;
import com.shengyu.framework.bpm.kernel.SyBpmTokenStore;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.dal.dataobject.SyBpmExecutionTokenDO;
import com.shengyu.module.bpm.dal.mysql.SyBpmExecutionTokenMapper;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * 基于 MyBatis-Plus 的 SyBpm 执行令牌存储实现（支持多节点 DB 级乐观锁 CAS）。
 *
 * @author 圣钰科技
 */
@Component
public class MyBatisSyBpmTokenStore implements SyBpmTokenStore {

    @Resource
    private SyBpmExecutionTokenMapper tokenMapper;

    @Override
    public void save(SyBpmExecutionToken token) {
        SyBpmExecutionTokenDO entity = toDO(token);
        SyBpmExecutionTokenDO existing = tokenMapper.selectById(token.getTokenId());
        if (existing == null) {
            tokenMapper.insert(entity);
        } else {
            tokenMapper.updateById(entity);
        }
    }

    @Override
    public Optional<SyBpmExecutionToken> findById(String tokenId) {
        if (tokenId == null) {
            return Optional.empty();
        }
        return Optional.ofNullable(tokenMapper.selectById(tokenId)).map(this::toDomain);
    }

    @Override
    public List<SyBpmExecutionToken> listActiveByInstanceId(Long instanceId) {
        if (instanceId == null) {
            return Collections.emptyList();
        }
        List<SyBpmExecutionTokenDO> rows = tokenMapper.selectList(new LambdaQueryWrapper<SyBpmExecutionTokenDO>()
                .eq(SyBpmExecutionTokenDO::getInstanceId, instanceId)
                .in(SyBpmExecutionTokenDO::getStatus, Arrays.asList(
                        SyBpmExecutionToken.TokenStatus.ACTIVE.name(),
                        SyBpmExecutionToken.TokenStatus.WAITING.name())));
        return rows == null ? Collections.emptyList()
                : rows.stream().map(this::toDomain).collect(Collectors.toList());
    }

    @Override
    public List<SyBpmExecutionToken> listByJoinGroup(String joinGroupId) {
        if (joinGroupId == null) {
            return Collections.emptyList();
        }
        List<SyBpmExecutionTokenDO> rows = tokenMapper.selectList(new LambdaQueryWrapper<SyBpmExecutionTokenDO>()
                .eq(SyBpmExecutionTokenDO::getJoinGroupId, joinGroupId));
        return rows == null ? Collections.emptyList()
                : rows.stream().map(this::toDomain).collect(Collectors.toList());
    }

    @Override
    public boolean compareAndSwapStatus(String tokenId,
                                        long expectedVersion,
                                        SyBpmExecutionToken.TokenStatus nextStatus) {
        int updated = tokenMapper.update(null, new LambdaUpdateWrapper<SyBpmExecutionTokenDO>()
                .eq(SyBpmExecutionTokenDO::getTokenId, tokenId)
                .eq(SyBpmExecutionTokenDO::getVersion, expectedVersion)
                .set(SyBpmExecutionTokenDO::getStatus, nextStatus.name())
                .set(SyBpmExecutionTokenDO::getVersion, expectedVersion + 1));
        return updated == 1;
    }

    @Override
    public boolean compareAndSwapNodeAndStatus(String tokenId,
                                               long expectedVersion,
                                               String nextNodeKey,
                                               SyBpmExecutionToken.TokenStatus nextStatus) {
        LambdaUpdateWrapper<SyBpmExecutionTokenDO> wrapper = new LambdaUpdateWrapper<SyBpmExecutionTokenDO>()
                .eq(SyBpmExecutionTokenDO::getTokenId, tokenId)
                .eq(SyBpmExecutionTokenDO::getVersion, expectedVersion)
                .set(SyBpmExecutionTokenDO::getStatus, nextStatus.name())
                .set(SyBpmExecutionTokenDO::getVersion, expectedVersion + 1);
        if (nextNodeKey != null) {
            wrapper.set(SyBpmExecutionTokenDO::getNodeKey, nextNodeKey);
        }
        return tokenMapper.update(null, wrapper) == 1;
    }

    private SyBpmExecutionTokenDO toDO(SyBpmExecutionToken token) {
        SyBpmExecutionTokenDO entity = new SyBpmExecutionTokenDO();
        entity.setTokenId(token.getTokenId());
        entity.setInstanceId(token.getInstanceId());
        entity.setParentTokenId(token.getParentTokenId());
        entity.setNodeKey(token.getNodeKey());
        entity.setJoinGroupId(token.getJoinGroupId());
        entity.setScopeKind(token.getScopeKind().name());
        entity.setStatus(token.getStatus().name());
        entity.setChildInstanceId(token.getChildInstanceId());
        entity.setVersion(token.getVersion());
        entity.setVariablesJson(JsonUtils.toJsonString(token.getVariables()));
        Long tenantId = TenantContextHolder.getTenantId();
        entity.setTenantId(tenantId != null ? tenantId : 0L);
        return entity;
    }

    @SuppressWarnings("unchecked")
    private SyBpmExecutionToken toDomain(SyBpmExecutionTokenDO entity) {
        Map<String, Object> vars = Collections.emptyMap();
        if (entity.getVariablesJson() != null && !entity.getVariablesJson().isBlank()) {
            try {
                Map<String, Object> parsed = JsonUtils.parseObject(entity.getVariablesJson(), Map.class);
                if (parsed != null) {
                    vars = parsed;
                }
            } catch (Exception ignored) {
            }
        }
        return new SyBpmExecutionToken(
                entity.getTokenId(),
                entity.getInstanceId(),
                entity.getParentTokenId(),
                entity.getNodeKey(),
                entity.getJoinGroupId(),
                SyBpmExecutionToken.ScopeKind.valueOf(entity.getScopeKind()),
                SyBpmExecutionToken.TokenStatus.valueOf(entity.getStatus()),
                entity.getChildInstanceId(),
                entity.getVersion() != null ? entity.getVersion() : 1L,
                vars
        );
    }
}
