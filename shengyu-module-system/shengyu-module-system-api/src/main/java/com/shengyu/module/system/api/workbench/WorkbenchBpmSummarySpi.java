package com.shengyu.module.system.api.workbench;

import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSearchRespDTO;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;

/**
 * 工作台 BPM 能力聚合 SPI（由 shengyu-module-bpm-biz 提供实现，解耦 system 与 bpm 模块）
 *
 * @author 圣钰科技
 */
public interface WorkbenchBpmSummarySpi {

    /**
     * 获取当前登录用户的工作台 BPM 行动驾驶舱统计与快捷发起流程列表
     *
     * @param userId 当前用户 ID
     * @return BPM 工作台汇总数据
     */
    WorkbenchBpmSummaryDTO getUserWorkbenchSummary(Long userId);

    /**
     * 轻量查询指定用户的待我审批数量（用于异步线程与 WebSocket 实时角标推送，不依赖当前线程 LoginUser）
     *
     * @param userId 目标用户 ID
     * @return 待审批任务数
     */
    default long countPendingApproval(Long userId) {
        WorkbenchBpmSummaryDTO summary = getUserWorkbenchSummary(userId);
        return summary != null ? summary.getPendingApprovalCount() : 0L;
    }

    /**
     * 工作台聚合搜索：检索当前用户可发起的流程模板与相关的审批单据
     *
     * @param userId  当前用户 ID
     * @param keyword 搜索关键词
     * @param limit   每类最大返回条数
     * @return 搜索结果
     */
    WorkbenchBpmSearchRespDTO searchForWorkbench(Long userId, String keyword, int limit);

}
