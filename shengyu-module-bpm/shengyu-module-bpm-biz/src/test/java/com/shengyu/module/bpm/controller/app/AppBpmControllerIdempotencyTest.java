package com.shengyu.module.bpm.controller.app;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import jakarta.servlet.http.HttpServletRequest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ValueOperations;

import java.time.Duration;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AppBpmControllerIdempotencyTest {

    @Mock
    private IBpmProcessTaskService bpmProcessTaskService;
    @Mock
    private IBpmTransferConfigureService bpmTransferConfigureService;
    @Mock
    private StringRedisTemplate stringRedisTemplate;
    @Mock
    private ValueOperations<String, String> valueOps;
    @Mock
    private HttpServletRequest request;

    @InjectMocks
    private AppBpmController controller;

    @Test
    void consent_rejectsDuplicateIdempotencyKey() {
        when(request.getHeader("X-Idempotency-Key")).thenReturn("idem-key-123");
        when(stringRedisTemplate.opsForValue()).thenReturn(valueOps);
        when(valueOps.setIfAbsent(contains("idem-key-123"), eq("1"), eq(Duration.ofSeconds(30))))
                .thenReturn(true, false);
        when(bpmProcessTaskService.consent(any(TaskApprovalDTO.class), eq(false))).thenReturn(true);

        TaskApprovalDTO dto = new TaskApprovalDTO();
        dto.setTaskId(8001L);

        assertTrue(controller.consent(dto, request).getData());
        assertThrows(ServiceException.class, () -> controller.consent(dto, request));
        verify(bpmProcessTaskService, times(1)).consent(dto, false);
    }

    @Test
    void saveMyTransferConfigure_acceptsNullableFields() {
        TaskTransferConfigureDTO dto = new TaskTransferConfigureDTO();
        dto.setEnable(0);
        when(bpmTransferConfigureService.saveMyConfigure(dto)).thenReturn(true);

        assertTrue(controller.saveMyTransferConfigure(dto).getData());
        verify(bpmTransferConfigureService).saveMyConfigure(dto);
    }

}
