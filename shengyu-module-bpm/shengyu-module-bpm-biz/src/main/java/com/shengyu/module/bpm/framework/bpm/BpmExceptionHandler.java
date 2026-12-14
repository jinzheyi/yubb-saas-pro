package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.exception.BpmException;
import com.shengyu.framework.common.pojo.CommonResult;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import static com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants.BAD_REQUEST;

/**
 * 将 BPM 引擎业务校验异常（BpmException）转换为可读的业务错误提示，避免落入通用 500 系统异常
 */
@Slf4j
@Order(Ordered.HIGHEST_PRECEDENCE)
@RestControllerAdvice
public class BpmExceptionHandler {

    @ExceptionHandler(BpmException.class)
    public CommonResult<?> handleBpmException(BpmException ex) {
        log.warn("[BpmExceptionHandler] BPM 业务校验未通过: {}", ex.getMessage());
        return CommonResult.error(BAD_REQUEST.getCode(), ex.getMessage());
    }
}
