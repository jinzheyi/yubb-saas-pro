package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Builder;
import lombok.Data;

import java.util.List;

@Schema(description = "平台端 - 租户独立库初始化与迁移校验结果 Response VO")
@Data
@Builder
public class TenantDataSourceInitRespVO {

    private String dsKey;
    private Long tenantId;
    private String dbType;
    private int totalBusinessTables;
    private int tablesCreated;
    private int tablesExisted;
    private long rowsMigrated;
    private boolean verified;
    private long elapsedMs;
    private String message;
    private List<String> mismatchedTables;

}
