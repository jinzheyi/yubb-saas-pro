package com.shengyu.module.platform.service.sensitiveword;

import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordPageReqVO;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.sensitiveword.PlatformSensitiveWordDO;
import com.shengyu.module.platform.dal.mysql.sensitiveword.PlatformSensitiveWordMapper;
import com.shengyu.module.platform.service.tenant.PlatformTenantService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

import jakarta.annotation.Resource;
import java.util.Collection;
import java.util.List;
import java.util.Objects;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.SENSITIVE_WORD_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.SENSITIVE_WORD_NOT_EXISTS;

/**
 * 敏感词 Service 实现类（平台主数据）
 */
@Service
@Slf4j
@Validated
public class PlatformSensitiveWordServiceImpl implements PlatformSensitiveWordService {

    /**
     * 内置标记：平台同步产生
     */
    public static final Integer BUILTIN_YES = 1;

    /**
     * 同步状态：已同步
     */
    public static final Integer SYNC_STATUS_SYNCED = 1;

    /**
     * 同步状态：未同步
     */
    public static final Integer SYNC_STATUS_NONE = 0;

    @Resource
    private PlatformSensitiveWordMapper platformSensitiveWordMapper;

    @Resource
    private PlatformTenantService platformTenantService;

    @Override
    public PageResult<PlatformSensitiveWordDO> getSensitiveWordPage(SensitiveWordPageReqVO pageReqVO) {
        return platformSensitiveWordMapper.selectPage(pageReqVO);
    }

    @Override
    public PlatformSensitiveWordDO getSensitiveWord(Long id) {
        PlatformSensitiveWordDO word = platformSensitiveWordMapper.selectById(id);
        // 只允许操作平台主数据行
        return word != null && Objects.equals(word.getTenantId(), PlatformSensitiveWordMapper.PLATFORM_TENANT_ID)
                ? word : null;
    }

    @Override
    public Long createSensitiveWord(SensitiveWordSaveReqVO createReqVO) {
        // 校验唯一性（平台维度）
        validateSensitiveWordNameUnique(null, createReqVO.getName());

        // 插入平台主数据（显式 tenant_id = 0）
        PlatformSensitiveWordDO word = BeanUtils.toBean(createReqVO, PlatformSensitiveWordDO.class);
        word.setId(null);
        word.setTenantId(PlatformSensitiveWordMapper.PLATFORM_TENANT_ID);
        word.setBuiltin(0);
        word.setSyncStatus(SYNC_STATUS_NONE);
        platformSensitiveWordMapper.insert(word);

        // 选择同步时，立即同步到全部租户
        if (Boolean.TRUE.equals(createReqVO.getSync())) {
            syncSensitiveWord(word);
        }
        return word.getId();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateSensitiveWord(SensitiveWordSaveReqVO updateReqVO) {
        PlatformSensitiveWordDO existing = validateSensitiveWordExists(updateReqVO.getId());
        validateSensitiveWordNameUnique(updateReqVO.getId(), updateReqVO.getName());

        // 更新主数据
        PlatformSensitiveWordDO updateObj = BeanUtils.toBean(updateReqVO, PlatformSensitiveWordDO.class);
        updateObj.setTenantId(PlatformSensitiveWordMapper.PLATFORM_TENANT_ID);
        platformSensitiveWordMapper.updateById(updateObj);

        // 已同步的词，内容变更后自动重新同步到全部租户
        if (SYNC_STATUS_SYNCED.equals(existing.getSyncStatus())) {
            syncSensitiveWordBatch0(List.of(updateReqVO.getId()));
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteSensitiveWord(Long id) {
        PlatformSensitiveWordDO existing = validateSensitiveWordExists(id);
        // 已同步的词，删除时自动从全部租户移除内置副本
        if (SYNC_STATUS_SYNCED.equals(existing.getSyncStatus())) {
            unsyncSensitiveWordBatch0(List.of(id));
        }
        platformSensitiveWordMapper.deleteById(id);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void syncSensitiveWordBatch(Collection<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return;
        }
        syncSensitiveWordBatch0(ids);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void unsyncSensitiveWordBatch(Collection<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return;
        }
        unsyncSensitiveWordBatch0(ids);
    }

    @Override
    public List<PlatformSensitiveWordDO> getEnabledSensitiveWordList() {
        return platformSensitiveWordMapper.selectListByStatus(null);
    }

    // ========== 内部方法 ==========

    private void syncSensitiveWordBatch0(Collection<Long> ids) {
        for (Long id : ids) {
            PlatformSensitiveWordDO word = getSensitiveWord(id);
            if (word == null) {
                continue;
            }
            syncSensitiveWord(word);
        }
    }

    /**
     * 同步单个主数据词到全部租户（幂等）
     */
    private void syncSensitiveWord(PlatformSensitiveWordDO word) {
        List<Long> tenantIds = platformTenantService.getTenantIdList();
        for (Long tenantId : tenantIds) {
            TenantUtils.execute(tenantId, () -> {
                // 先移除租户侧同名内置词副本（重同步场景）
                platformSensitiveWordMapper.delete(new LambdaQueryWrapper<PlatformSensitiveWordDO>()
                        .eq(PlatformSensitiveWordDO::getName, word.getName())
                        .eq(PlatformSensitiveWordDO::getBuiltin, BUILTIN_YES));
                // 租户自建了同名词时不覆盖（保留租户自有数据，仅主数据状态生效）
                if (platformSensitiveWordMapper.selectOne(PlatformSensitiveWordDO::getName, word.getName()) != null) {
                    log.info("[syncSensitiveWord][租户({}) 已自建同名敏感词({})，跳过同步]", tenantId, word.getName());
                    return;
                }
                PlatformSensitiveWordDO copy = new PlatformSensitiveWordDO();
                copy.setName(word.getName());
                copy.setDescription(word.getDescription());
                copy.setTags(word.getTags());
                copy.setStatus(word.getStatus());
                copy.setBuiltin(BUILTIN_YES);
                // tenant_id 由租户拦截器自动填充
                platformSensitiveWordMapper.insert(copy);
            });
        }
        // 更新主数据同步状态
        PlatformSensitiveWordDO update = new PlatformSensitiveWordDO();
        update.setId(word.getId());
        update.setSyncStatus(SYNC_STATUS_SYNCED);
        platformSensitiveWordMapper.updateById(update);
    }

    private void unsyncSensitiveWordBatch0(Collection<Long> ids) {
        List<Long> tenantIds = platformTenantService.getTenantIdList();
        for (Long id : ids) {
            PlatformSensitiveWordDO word = getSensitiveWord(id);
            if (word == null) {
                continue;
            }
            for (Long tenantId : tenantIds) {
                TenantUtils.execute(tenantId, () ->
                        platformSensitiveWordMapper.delete(new LambdaQueryWrapper<PlatformSensitiveWordDO>()
                                .eq(PlatformSensitiveWordDO::getName, word.getName())
                                .eq(PlatformSensitiveWordDO::getBuiltin, BUILTIN_YES)));
            }
            PlatformSensitiveWordDO update = new PlatformSensitiveWordDO();
            update.setId(word.getId());
            update.setSyncStatus(SYNC_STATUS_NONE);
            platformSensitiveWordMapper.updateById(update);
        }
    }

    private PlatformSensitiveWordDO validateSensitiveWordExists(Long id) {
        PlatformSensitiveWordDO word = getSensitiveWord(id);
        if (word == null) {
            throw exception(SENSITIVE_WORD_NOT_EXISTS);
        }
        return word;
    }

    private void validateSensitiveWordNameUnique(Long id, String name) {
        PlatformSensitiveWordDO word = platformSensitiveWordMapper.selectByName(name);
        if (word == null) {
            return;
        }
        if (id == null || !word.getId().equals(id)) {
            throw exception(SENSITIVE_WORD_EXISTS);
        }
    }

}
