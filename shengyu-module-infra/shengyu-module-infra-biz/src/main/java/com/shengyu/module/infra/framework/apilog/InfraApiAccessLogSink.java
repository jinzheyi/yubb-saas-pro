package com.shengyu.module.infra.framework.apilog;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.apilog.core.service.ApiAccessLog;
import com.shengyu.framework.apilog.core.service.ApiAccessLogSink;
import com.shengyu.module.infra.api.logger.ApiAccessLogApi;
import com.shengyu.module.infra.api.logger.dto.ApiAccessLogCreateReqDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * infra 对核心访问日志 SPI 的适配器。
 */
@Component
@RequiredArgsConstructor
public class InfraApiAccessLogSink implements ApiAccessLogSink {

    private final ApiAccessLogApi apiAccessLogApi;

    @Override
    public void append(ApiAccessLog accessLog) {
        ApiAccessLogCreateReqDTO request = BeanUtil.copyProperties(accessLog, ApiAccessLogCreateReqDTO.class);
        apiAccessLogApi.createApiAccessLog(request);
    }

}
