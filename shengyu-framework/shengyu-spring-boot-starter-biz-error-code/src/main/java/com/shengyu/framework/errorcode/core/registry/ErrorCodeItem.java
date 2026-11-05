package com.shengyu.framework.errorcode.core.registry;

import java.time.LocalDateTime;

/**
 * 核心错误码交换模型。
 */
public final class ErrorCodeItem {

    private final String applicationName;
    private final Integer code;
    private final String message;
    private final LocalDateTime updateTime;

    public ErrorCodeItem(String applicationName, Integer code, String message, LocalDateTime updateTime) {
        this.applicationName = applicationName;
        this.code = code;
        this.message = message;
        this.updateTime = updateTime;
    }

    public String getApplicationName() {
        return applicationName;
    }

    public Integer getCode() {
        return code;
    }

    public String getMessage() {
        return message;
    }

    public LocalDateTime getUpdateTime() {
        return updateTime;
    }

}
