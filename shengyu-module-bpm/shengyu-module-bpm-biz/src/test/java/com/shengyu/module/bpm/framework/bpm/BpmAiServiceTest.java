package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO;
import com.shengyu.framework.bpm.core.ai.BpmAiChatRequest;
import com.shengyu.framework.bpm.core.ai.BpmAiChatResponse;
import com.shengyu.framework.bpm.core.ai.BpmAiModelClient;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewRequest;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewResult;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewService;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmAiReviewReqVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.impl.BpmAiServiceImpl;
import com.shengyu.module.system.api.ai.AiModelApi;
import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collections;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

/**
 * 业务侧 AI 审单适配测试：表单/审批历史抽取、模型客户端 SPI 适配
 */
class BpmAiServiceTest {

    @Test
    void reviewSummaryExtractsFormDataAndHistoryAndDelegatesToCore() {
        IBpmProcessTaskService taskService = Mockito.mock(IBpmProcessTaskService.class);
        BpmAiReviewService reviewService = Mockito.mock(BpmAiReviewService.class);
        AtomicReference<BpmAiReviewRequest> captured = new AtomicReference<>();
        when(reviewService.review(any())).thenAnswer(inv -> {
            captured.set(inv.getArgument(0));
            return BpmAiReviewResult.builder().success(true).summary("摘要").riskLevel("LOW")
                    .suggestedAction("AGREE").suggestedComment("同意").confidence(0.9D).build();
        });

        TaskApprovalVO vo = new TaskApprovalVO();
        vo.setInstanceId(1001L);
        vo.setProcessName("费用报销");
        vo.setFormContent("{\"formData\":{\"amount\":12000,\"reason\":\"差旅报销\"}}");

        BpmProcessApproval pending = new BpmProcessApproval();
        pending.setType(-1);
        pending.setTaskName("财务审批");
        BpmProcessApproval history = new BpmProcessApproval();
        history.setType(1);
        history.setTaskName("发起申请");
        history.setCreatorName("张三");
        history.setCreateTime(LocalDateTime.of(2026, 12, 18, 10, 0));
        BpmApprovalContentDTO content = new BpmApprovalContentDTO();
        content.setOpinion("请审批");
        history.setContent(content);
        vo.setProcessApprovals(Arrays.asList(history, pending));

        when(taskService.approvalInfo(any())).thenReturn(vo);

        BpmAiServiceImpl service = new BpmAiServiceImpl();
        ReflectionTestUtils.setField(service, "bpmProcessTaskService", taskService);
        ReflectionTestUtils.setField(service, "bpmAiReviewService", reviewService);

        BpmAiReviewReqVO reqVO = new BpmAiReviewReqVO();
        reqVO.setInstanceId(1001L);
        reqVO.setCustomPrompt("重点关注金额");
        BpmAiReviewResult result = service.reviewSummary(reqVO);

        assertTrue(result.isSuccess());
        assertEquals("摘要", result.getSummary());
        BpmAiReviewRequest request = captured.get();
        assertNotNull(request);
        assertEquals("费用报销", request.getProcessName());
        assertEquals("财务审批", request.getNodeName());
        assertEquals(12000, request.getFormData().get("amount"));
        assertEquals("重点关注金额", request.getCustomPrompt());
        assertEquals(1, request.getApprovalHistory().size());
        assertEquals("张三", request.getApprovalHistory().get(0).getActorName());
        assertEquals("发起申请", request.getApprovalHistory().get(0).getAction());
        assertEquals("请审批", request.getApprovalHistory().get(0).getComment());
        // 验证 BpmProcessApproval 自描述字段与 ApprovalActionType 严格一致
        assertEquals("START", history.getTypeKey());
        assertEquals("发起申请", history.getTypeName());
        assertEquals("success", history.getTypeTone());
        assertEquals("PENDING", pending.getTypeKey());
        assertEquals("审批中", pending.getTypeName());
        assertEquals("primary", pending.getTypeTone());
    }

    @Test
    void aiModelClientImplMapsRequestAndResponse() {
        AiModelApi aiModelApi = Mockito.mock(AiModelApi.class);
        when(aiModelApi.isAvailable()).thenReturn(true);
        AtomicReference<AiChatReqDTO> captured = new AtomicReference<>();
        when(aiModelApi.chat(any())).thenAnswer(inv -> {
            captured.set(inv.getArgument(0));
            AiChatRespDTO resp = new AiChatRespDTO();
            resp.setSuccess(true);
            resp.setContent("{\"summary\":\"ok\"}");
            resp.setModel("deepseek-chat");
            resp.setPromptTokens(10L);
            resp.setCompletionTokens(5L);
            resp.setTotalTimeMs(120L);
            return resp;
        });
        BpmAiModelClientImpl client = new BpmAiModelClientImpl();
        ReflectionTestUtils.setField(client, "aiModelApi", aiModelApi);

        assertTrue(client.isAvailable());
        BpmAiChatResponse response = client.chat(BpmAiChatRequest.builder()
                .systemPrompt("sys").userPrompt("user").temperature(0.1D).maxTokens(256).timeoutSeconds(10).build());
        assertTrue(response.isSuccess());
        assertEquals("{\"summary\":\"ok\"}", response.getContent());
        assertEquals("deepseek-chat", response.getModel());
        assertEquals(10L, response.getPromptTokens());
        assertEquals("sys", captured.get().getSystemPrompt());
        assertEquals("user", captured.get().getUserPrompt());
        assertEquals(10, captured.get().getTimeoutSeconds());

        // 失败响应透传错误信息
        when(aiModelApi.chat(any())).thenReturn(AiChatRespDTO.failure("HTTP 401: invalid api key"));
        BpmAiChatResponse failed = client.chat(BpmAiChatRequest.builder().userPrompt("u").build());
        assertFalse(failed.isSuccess());
        assertTrue(failed.getErrorMessage().contains("401"));
    }

    @Test
    void aiModelClientImplReportsUnavailable() {
        AiModelApi aiModelApi = Mockito.mock(AiModelApi.class);
        when(aiModelApi.isAvailable()).thenReturn(false);
        BpmAiModelClientImpl client = new BpmAiModelClientImpl();
        ReflectionTestUtils.setField(client, "aiModelApi", aiModelApi);
        assertFalse(client.isAvailable());
        assertFalse(client.chat(BpmAiChatRequest.builder().userPrompt("u").build()).isSuccess());
    }

    @Test
    void reviewSummaryReturnsFailureWhenInstanceMissing() {
        IBpmProcessTaskService taskService = Mockito.mock(IBpmProcessTaskService.class);
        BpmAiReviewService reviewService = Mockito.mock(BpmAiReviewService.class);
        when(taskService.approvalInfo(any())).thenReturn(null);
        BpmAiServiceImpl service = new BpmAiServiceImpl();
        ReflectionTestUtils.setField(service, "bpmProcessTaskService", taskService);
        ReflectionTestUtils.setField(service, "bpmAiReviewService", reviewService);
        BpmAiReviewReqVO reqVO = new BpmAiReviewReqVO();
        reqVO.setInstanceId(999L);
        BpmAiReviewResult result = service.reviewSummary(reqVO);
        assertFalse(result.isSuccess());
        assertTrue(result.getErrorMessage().contains("未找到"));
    }
}
