package com.shengyu.framework.errorcode.core.registry;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 错误码存储端口。
 */
public interface ErrorCodeRegistry {

    /**
     * 增量读取错误码。
     */
    List<ErrorCodeItem> find(String applicationName, LocalDateTime minUpdateTime);

    /**
     * 写入自动扫描得到的错误码。
     */
    void register(List<ErrorCodeItem> errorCodes);

}
