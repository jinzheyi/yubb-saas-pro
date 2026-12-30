package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewHistoryItem;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewRequest;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewResult;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewService;
import com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO;
import com.shengyu.framework.bpm.common.enums.ApprovalActionType;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmAiReviewReqVO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.module.bpm.framework.bpm.BpmFormHelper;
import com.shengyu.module.bpm.service.IBpmAiService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;

/**
 * 流程 AI 审单服务实现：从审批详情中抽取表单数据、当前节点与审批历史，
 * 交给 core 的 {@link BpmAiReviewService} 完成提示词组装、模型调用与结果解析。
 */
@Slf4j
@Service
public class BpmAiServiceImpl implements IBpmAiService {

    private static final DateTimeFormatter TIME_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    @Resource
    private IBpmProcessTaskService bpmProcessTaskService;

    @Resource
    private BpmAiReviewService bpmAiReviewService;

    @Override
    public BpmAiReviewResult reviewSummary(BpmAiReviewReqVO reqVO) {
        if (com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUser() != null) {
            bpmProcessTaskService.assertInstanceReadable(reqVO.getInstanceId());
        }
        ProcessInfoDTO dto = new ProcessInfoDTO();
        dto.setInstanceId(reqVO.getInstanceId());
        TaskApprovalVO detail = bpmProcessTaskService.approvalInfo(dto);
        if (detail == null) {
            return BpmAiReviewResult.failure("未找到对应的流程实例");
        }

        Map<String, Object> formData = Collections.emptyMap();
        if (StrUtil.isNotBlank(detail.getFormContent())) {
            try {
                Map<String, Object> args = BpmFormHelper.convertArgs(detail.getFormContent());
                if (args != null) {
                    formData = args;
                }
            } catch (Exception e) {
                log.warn("[BpmAiService] 解析流程表单内容失败, instanceId={}: {}", reqVO.getInstanceId(), e.getMessage());
            }
        }

        List<BpmAiReviewHistoryItem> history = buildHistory(detail.getProcessApprovals());
        String currentNodeName = resolveCurrentNodeName(detail.getProcessApprovals());

        BpmAiReviewRequest request = BpmAiReviewRequest.builder()
                .instanceId(detail.getInstanceId())
                .processName(detail.getProcessName())
                .nodeName(currentNodeName)
                .formData(formData)
                .approvalHistory(history)
                .customPrompt(reqVO.getCustomPrompt())
                .build();
        return bpmAiReviewService.review(request);
    }

    private List<BpmAiReviewHistoryItem> buildHistory(List<BpmProcessApproval> approvals) {
        if (CollUtil.isEmpty(approvals)) {
            return Collections.emptyList();
        }
        List<BpmAiReviewHistoryItem> history = new ArrayList<>();
        for (BpmProcessApproval approval : approvals) {
            if (approval == null || ApprovalActionType.PENDING.eq(approval.getType())) {
                continue;
            }
            BpmApprovalContentDTO content = approval.getContent();
            String opinion = content != null ? content.getOpinion() : null;
            String actorName = StrUtil.blankToDefault(approval.getCreatorName(),
                    StrUtil.blankToDefault(approval.getCreateBy(), approval.getCreator()));
            history.add(BpmAiReviewHistoryItem.builder()
                    .nodeName(approval.getTaskName())
                    .actorName(actorName)
                    .action(ApprovalActionType.labelOfOrDefault(approval.getType(), "办理"))
                    .comment(opinion)
                    .time(approval.getCreateTime() != null ? approval.getCreateTime().format(TIME_FORMATTER) : null)
                    .build());
        }
        return history;
    }

    private String resolveCurrentNodeName(List<BpmProcessApproval> approvals) {
        if (CollUtil.isNotEmpty(approvals)) {
            for (BpmProcessApproval approval : approvals) {
                if (approval != null && ApprovalActionType.PENDING.eq(approval.getType())) {
                    return approval.getTaskName();
                }
            }
        }
        return null;
    }
}
