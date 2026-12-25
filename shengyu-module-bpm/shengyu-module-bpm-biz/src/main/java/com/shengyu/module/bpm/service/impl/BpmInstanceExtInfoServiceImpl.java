package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.BooleanUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo;
import com.shengyu.module.bpm.dal.mysql.BpmInstanceExtInfoMapper;
import com.shengyu.module.bpm.service.IBpmInstanceExtInfoService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 流程实例扩展信息（标题 / 紧急程度）Service 实现
 *
 * @author 圣钰科技
 */
@Slf4j
@Service
public class BpmInstanceExtInfoServiceImpl implements IBpmInstanceExtInfoService {

    private static final int TITLE_MAX_LENGTH = 200;

    @Resource
    private BpmInstanceExtInfoMapper bpmInstanceExtInfoMapper;

    @Override
    public void saveInfo(Long instanceId, String title, Boolean urgent) {
        if (instanceId == null) {
            return;
        }
        String safeTitle = StrUtil.trim(title);
        if (StrUtil.isBlank(safeTitle)) {
            safeTitle = null;
        } else if (safeTitle.length() > TITLE_MAX_LENGTH) {
            safeTitle = safeTitle.substring(0, TITLE_MAX_LENGTH);
        }
        boolean safeUrgent = BooleanUtil.isTrue(urgent);
        BpmInstanceExtInfo existing = getByInstanceId(instanceId);
        if (existing == null) {
            BpmInstanceExtInfo info = new BpmInstanceExtInfo();
            info.setInstanceId(instanceId);
            info.setTitle(safeTitle);
            info.setUrgent(safeUrgent);
            try {
                bpmInstanceExtInfoMapper.insert(info);
                return;
            } catch (DuplicateKeyException e) {
                // 并发发起时唯一键冲突，回退为更新
                existing = getByInstanceId(instanceId);
                if (existing == null) {
                    throw e;
                }
            }
        }
        if (StrUtil.equals(safeTitle, existing.getTitle()) && safeUrgent == BooleanUtil.isTrue(existing.getUrgent())) {
            return;
        }
        existing.setTitle(safeTitle);
        existing.setUrgent(safeUrgent);
        bpmInstanceExtInfoMapper.updateById(existing);
    }

    @Override
    public BpmInstanceExtInfo getByInstanceId(Long instanceId) {
        if (instanceId == null) {
            return null;
        }
        List<BpmInstanceExtInfo> list = bpmInstanceExtInfoMapper.selectList(
                new LambdaQueryWrapper<BpmInstanceExtInfo>()
                        .eq(BpmInstanceExtInfo::getInstanceId, instanceId)
                        .last("LIMIT 1"));
        return CollUtil.isEmpty(list) ? null : list.get(0);
    }

    @Override
    public Map<Long, BpmInstanceExtInfo> getMapByInstanceIds(Collection<Long> instanceIds) {
        if (CollUtil.isEmpty(instanceIds)) {
            return Collections.emptyMap();
        }
        List<BpmInstanceExtInfo> list = bpmInstanceExtInfoMapper.selectList(
                new LambdaQueryWrapper<BpmInstanceExtInfo>()
                        .in(BpmInstanceExtInfo::getInstanceId, instanceIds));
        if (CollUtil.isEmpty(list)) {
            return Collections.emptyMap();
        }
        Map<Long, BpmInstanceExtInfo> result = new HashMap<>(list.size());
        for (BpmInstanceExtInfo info : list) {
            if (info.getInstanceId() != null) {
                result.putIfAbsent(info.getInstanceId(), info);
            }
        }
        return result;
    }
}
