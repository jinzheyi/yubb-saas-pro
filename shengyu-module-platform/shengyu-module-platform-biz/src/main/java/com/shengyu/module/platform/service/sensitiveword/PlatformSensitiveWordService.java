package com.shengyu.module.platform.service.sensitiveword;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordPageReqVO;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.sensitiveword.PlatformSensitiveWordDO;

import java.util.Collection;
import java.util.List;

/**
 * 敏感词 Service 接口（平台主数据）
 *
 * 设计说明：
 * * system_sensitive_word 表同时承载平台主数据（tenant_id = 0）与租户数据（tenant_id > 0）；
 * * 平台主数据可批量同步到全部租户，同步产生的租户行 builtin = 1，租户端只读；
 * * 敏感词校验缓存（system 模块）按 updateTime 轮询全局刷新，无需额外失效。
 */
public interface PlatformSensitiveWordService {

    /**
     * 获得敏感词分页（仅平台主数据）
     */
    PageResult<PlatformSensitiveWordDO> getSensitiveWordPage(SensitiveWordPageReqVO pageReqVO);

    /**
     * 获得敏感词详情（仅平台主数据）
     */
    PlatformSensitiveWordDO getSensitiveWord(Long id);

    /**
     * 创建敏感词主数据；sync = true 时立即同步到全部租户
     */
    Long createSensitiveWord(SensitiveWordSaveReqVO createReqVO);

    /**
     * 更新敏感词主数据；已同步的自动重新同步
     */
    void updateSensitiveWord(SensitiveWordSaveReqVO updateReqVO);

    /**
     * 删除敏感词主数据；已同步的自动从全部租户移除
     */
    void deleteSensitiveWord(Long id);

    /**
     * 批量同步到全部租户（幂等：重置租户侧同名内置词后重插）
     */
    void syncSensitiveWordBatch(Collection<Long> ids);

    /**
     * 批量取消同步（移除全部租户侧内置词副本）
     */
    void unsyncSensitiveWordBatch(Collection<Long> ids);

    /**
     * 获得全部平台主数据敏感词（状态启用）
     */
    List<PlatformSensitiveWordDO> getEnabledSensitiveWordList();

}
