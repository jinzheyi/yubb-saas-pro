package com.shengyu.module.infra.framework.apilog;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.apilog.core.service.ApiErrorLog;
import com.shengyu.framework.apilog.core.service.ApiErrorLogSink;
import com.shengyu.module.infra.api.logger.ApiErrorLogApi;
import com.shengyu.module.infra.api.logger.dto.ApiErrorLogCreateReqDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * infra 对核心异常日志 SPI 的适配器。
 */
@Component
@RequiredArgsConstructor
public class InfraApiErrorLogSink implements ApiErrorLogSink {

    private final ApiErrorLogApi apiErrorLogApi;

    @Override
    public void append(ApiErrorLog errorLog) {
        ApiErrorLogCreateReqDTO request = BeanUtil.copyProperties(errorLog, ApiErrorLogCreateReqDTO.class);
        apiErrorLogApi.createApiErrorLog(request);
    }

}
