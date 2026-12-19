package com.shengyu.module.bpm.service;

import com.shengyu.framework.bpm.core.ai.BpmAiReviewResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmAiReviewReqVO;

/**
 * 流程 AI 审单服务（业务侧适配）
 */
public interface IBpmAiService {

    /**
     * 对指定流程实例进行 AI 辅助审单（汇总表单、审批历史与当前节点信息）
     */
    BpmAiReviewResult reviewSummary(BpmAiReviewReqVO reqVO);
}
