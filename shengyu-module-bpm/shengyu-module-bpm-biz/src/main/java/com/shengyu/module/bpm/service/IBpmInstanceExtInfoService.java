package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo;

import java.util.Collection;
import java.util.Map;

/**
 * 流程实例扩展信息（标题 / 紧急程度）Service
 *
 * @author 圣钰科技
 */
public interface IBpmInstanceExtInfoService {

    /**
     * 保存或覆盖流程实例扩展信息
     *
     * @param instanceId 流程实例ID
     * @param title      流程标题（为空时使用流程名称）
     * @param urgent     是否加急
     */
    void saveInfo(Long instanceId, String title, Boolean urgent);

    /**
     * 按实例ID获取扩展信息
     */
    BpmInstanceExtInfo getByInstanceId(Long instanceId);

    /**
     * 批量获取实例扩展信息，key 为实例ID
     */
    Map<Long, BpmInstanceExtInfo> getMapByInstanceIds(Collection<Long> instanceIds);
}
