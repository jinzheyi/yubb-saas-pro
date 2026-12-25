package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

@Schema(description = "平台端 - 租户数据源 Response VO（敏感凭证已脱敏，不返回明文密码）")
@Data
@Builder
public class TenantDataSourceRespVO {

    private Long id;
    private Long tenantId;
    private String dsKey;
    private String name;
    private String dbType;
    private String jdbcUrl;
    private String username;
    private String networkMode;
    private String sshHost;
    private Integer sshPort;
    private String sshUsername;
    private String remoteDbHost;
    private Integer remoteDbPort;
    private String sslTrustStorePath;
    private Integer maxPoolSize;
    private Integer minIdle;
    private Long connectionTimeoutMs;
    private Integer socketTimeoutMs;
    private Integer status;
    private String healthStatus;
    private LocalDateTime lastCheckTime;
    private String lastCheckMessage;
    private String circuitBreakerState;
    private Boolean activeInPool;
    private Long boundTenantCount;
    private String remark;
    private LocalDateTime createTime;

}
