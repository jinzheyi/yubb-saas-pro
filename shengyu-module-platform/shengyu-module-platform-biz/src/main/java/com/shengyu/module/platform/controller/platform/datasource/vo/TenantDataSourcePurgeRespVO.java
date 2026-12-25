package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Builder;
import lombok.Data;

@Schema(description = "平台端 - 清理共享主库历史残留数据结果 Response VO")
@Data
@Builder
public class TenantDataSourcePurgeRespVO {

    private Long tenantId;
    private String activePrimaryDsKey;
    private int tablesScanned;
    private int tablesPurged;
    private long rowsPurged;
    private long elapsedMs;
    private String message;

}
