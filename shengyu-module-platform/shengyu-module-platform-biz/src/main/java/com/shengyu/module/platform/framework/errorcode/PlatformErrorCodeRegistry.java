package com.shengyu.module.platform.framework.errorcode;

import com.shengyu.framework.errorcode.core.registry.ErrorCodeItem;
import com.shengyu.framework.errorcode.core.registry.ErrorCodeRegistry;
import com.shengyu.module.platform.api.errorcode.ErrorCodeApi;
import com.shengyu.module.platform.api.errorcode.dto.ErrorCodeAutoGenerateReqDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

/**
 * platform 对错误码注册端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformErrorCodeRegistry implements ErrorCodeRegistry {

    private final ErrorCodeApi errorCodeApi;

    @Override
    public List<ErrorCodeItem> find(String applicationName, LocalDateTime minUpdateTime) {
        return errorCodeApi.getErrorCodeList(applicationName, minUpdateTime).stream()
                .map(item -> new ErrorCodeItem(null, item.getCode(), item.getMessage(), item.getUpdateTime()))
                .collect(Collectors.toList());
    }

    @Override
    public void register(List<ErrorCodeItem> errorCodes) {
        List<ErrorCodeAutoGenerateReqDTO> requests = errorCodes.stream().map(item ->
                new ErrorCodeAutoGenerateReqDTO().setApplicationName(item.getApplicationName())
                        .setCode(item.getCode()).setMessage(item.getMessage()))
                .collect(Collectors.toList());
        errorCodeApi.autoGenerateErrorCodeList(requests);
    }

}
