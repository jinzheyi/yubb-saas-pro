package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchFavorite;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchRecent;
import com.shengyu.module.bpm.dal.mysql.BpmLaunchFavoriteMapper;
import com.shengyu.module.bpm.dal.mysql.BpmLaunchRecentMapper;
import com.shengyu.module.bpm.service.IBpmLaunchFavoriteService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 流程发起快捷入口（收藏 / 最近发起）Service 实现
 *
 * @author 圣钰科技
 */
@Service
public class BpmLaunchFavoriteServiceImpl implements IBpmLaunchFavoriteService {

    /**
     * 最近发起保留条数
     */
    private static final int RECENT_LIMIT = 12;

    @Resource
    private BpmLaunchFavoriteMapper bpmLaunchFavoriteMapper;

    @Resource
    private BpmLaunchRecentMapper bpmLaunchRecentMapper;

    @Override
    public BpmLaunchOverviewVO getOverview(Long userId) {
        BpmLaunchOverviewVO vo = new BpmLaunchOverviewVO();
        if (userId == null) {
            vo.setFavoriteProcessIds(Collections.emptyList());
            vo.setRecentProcessIds(Collections.emptyList());
            return vo;
        }
        List<BpmLaunchFavorite> favorites = bpmLaunchFavoriteMapper.selectListByUser(userId);
        vo.setFavoriteProcessIds(favorites.stream()
                .map(BpmLaunchFavorite::getProcessId)
                .filter(java.util.Objects::nonNull)
                .distinct()
                .collect(Collectors.toList()));
        List<BpmLaunchRecent> recents = bpmLaunchRecentMapper.selectListByUser(userId, RECENT_LIMIT);
        vo.setRecentProcessIds(recents.stream()
                .map(BpmLaunchRecent::getProcessId)
                .filter(java.util.Objects::nonNull)
                .distinct()
                .collect(Collectors.toList()));
        return vo;
    }

    @Override
    public boolean toggleFavorite(Long userId, Long processId) {
        if (userId == null || processId == null) {
            return false;
        }
        BpmLaunchFavorite existing = bpmLaunchFavoriteMapper.selectByUserAndProcess(userId, processId);
        if (existing != null) {
            bpmLaunchFavoriteMapper.deleteById(existing.getId());
            return false;
        }
        BpmLaunchFavorite favorite = new BpmLaunchFavorite();
        favorite.setUserId(userId);
        favorite.setProcessId(processId);
        try {
            bpmLaunchFavoriteMapper.insert(favorite);
        } catch (DuplicateKeyException ignored) {
            // 取消收藏后软删除行仍占用唯一索引，重新收藏时恢复该行；并发重复收藏则影响0行
            bpmLaunchFavoriteMapper.restoreDeleted(userId, processId);
        }
        return true;
    }

    @Override
    public void recordRecent(Long userId, Long processId) {
        if (userId == null || processId == null) {
            return;
        }
        Date now = new Date();
        BpmLaunchRecent existing = bpmLaunchRecentMapper.selectByUserAndProcess(userId, processId);
        if (existing != null) {
            existing.setLastLaunchTime(now);
            bpmLaunchRecentMapper.updateById(existing);
            return;
        }
        BpmLaunchRecent recent = new BpmLaunchRecent();
        recent.setUserId(userId);
        recent.setProcessId(processId);
        recent.setLastLaunchTime(now);
        try {
            bpmLaunchRecentMapper.insert(recent);
        } catch (DuplicateKeyException ignored) {
            BpmLaunchRecent concurrent = bpmLaunchRecentMapper.selectByUserAndProcess(userId, processId);
            if (concurrent != null) {
                concurrent.setLastLaunchTime(now);
                bpmLaunchRecentMapper.updateById(concurrent);
            }
        }
    }
}
