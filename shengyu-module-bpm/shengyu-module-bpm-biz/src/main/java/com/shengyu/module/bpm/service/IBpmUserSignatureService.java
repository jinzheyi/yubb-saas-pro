package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.dal.dataobject.BpmUserSignatureDO;

import java.util.List;

/**
 * BPM 个人电子签章服务接口
 */
public interface IBpmUserSignatureService {

    /**
     * 查询指定用户的启用签章列表（默认签章排最前）
     */
    List<BpmUserSignatureDO> listMySignatures(Long userId);

    /**
     * 获取指定用户的默认签章（若未设置默认，返回第一条启用签章；若无则返回 null）
     */
    BpmUserSignatureDO getDefaultSignature(Long userId);

    /**
     * 新增或更新个人签章
     */
    Long saveSignature(Long userId, BpmUserSignatureDO signature);

    /**
     * 删除个人签章（仅限本人）
     */
    void deleteSignature(Long userId, Long id);

    /**
     * 设为默认签章（仅限本人）
     */
    void setDefaultSignature(Long userId, Long id);
}
