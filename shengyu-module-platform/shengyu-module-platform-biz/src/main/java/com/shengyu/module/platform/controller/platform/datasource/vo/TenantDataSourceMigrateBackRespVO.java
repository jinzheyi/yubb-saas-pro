package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Builder;
import lombok.Data;

import java.util.List;

@Schema(description = "平台端 - 租户独立库反向回迁至共享主库结果 Response VO")
@Data
@Builder
public class TenantDataSourceMigrateBackRespVO {

    private Long tenantId;
    private String sourceDsKey;
    private int totalBusinessTables;
    private int tablesSynced;
    private long rowsDeletedFromShared;
    private long rowsMigratedBack;
    private boolean verified;
    private long elapsedMs;
    private String message;
    private List<String> mismatchedTables;

}
