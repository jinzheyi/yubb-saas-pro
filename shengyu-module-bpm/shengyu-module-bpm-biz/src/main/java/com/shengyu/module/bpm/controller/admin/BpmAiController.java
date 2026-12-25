package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.bpm.core.ai.BpmAiReviewResult;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmAiReviewReqVO;
import com.shengyu.module.bpm.service.IBpmAiService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.annotation.Resource;

/**
 * 流程 AI 审单助手接口（仅作审批参考，不替代人工决策）
 */
@Tag(name = "管理后台 - 流程 AI 审单")
@RestController
@RequestMapping("/bpm/ai")
@Validated
public class BpmAiController {

    @Resource
    private IBpmAiService bpmAiService;

    @PostMapping("/review-summary")
    @Operation(summary = "AI 审单助手：生成单据摘要、风险点与审批建议")
    public CommonResult<BpmAiReviewResult> reviewSummary(@Validated @RequestBody BpmAiReviewReqVO reqVO) {
        return CommonResult.success(bpmAiService.reviewSummary(reqVO));
    }
}
