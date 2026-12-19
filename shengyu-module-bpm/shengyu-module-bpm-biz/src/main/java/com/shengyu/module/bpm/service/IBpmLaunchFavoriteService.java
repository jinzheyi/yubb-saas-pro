package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;

/**
 * 流程发起快捷入口（收藏 / 最近发起）Service
 *
 * @author 圣钰科技
 */
public interface IBpmLaunchFavoriteService {

    /**
     * 获取当前用户的收藏与最近发起列表
     */
    BpmLaunchOverviewVO getOverview(Long userId);

    /**
     * 收藏 / 取消收藏
     *
     * @return true-收藏成功 false-已取消收藏
     */
    boolean toggleFavorite(Long userId, Long processId);

    /**
     * 记录一次流程发起，用于“最近发起”排序
     */
    void recordRecent(Long userId, Long processId);
}
