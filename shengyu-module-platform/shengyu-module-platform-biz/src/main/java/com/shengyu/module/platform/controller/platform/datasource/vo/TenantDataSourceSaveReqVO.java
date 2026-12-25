package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Schema(description = "平台端 - 租户数据源新增/修改 Request VO")
@Data
public class TenantDataSourceSaveReqVO {

    @Schema(description = "主键编号（更新时必传）")
    private Long id;

    @Schema(description = "归属租户编号（该数据源仅限归属租户管理与绑定）")
    private Long tenantId;

    @Schema(description = "数据源全局唯一 key", requiredMode = Schema.RequiredMode.REQUIRED, example = "tenant_ds_vip01")
    @NotBlank(message = "数据源 key 不能为空")
    private String dsKey;

    @Schema(description = "数据源名称", requiredMode = Schema.RequiredMode.REQUIRED, example = "华东 VIP 专属 MySQL")
    @NotBlank(message = "数据源名称不能为空")
    private String name;

    @Schema(description = "数据库类型（MYSQL / POSTGRESQL / DM8）", requiredMode = Schema.RequiredMode.REQUIRED, example = "MYSQL")
    @NotBlank(message = "数据库类型不能为空")
    private String dbType;

    @Schema(description = "JDBC 连接串", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "JDBC 连接串不能为空")
    private String jdbcUrl;

    @Schema(description = "用户名", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "用户名不能为空")
    private String username;

    @Schema(description = "密码（新增必传；更新留空表示不修改）")
    private String password;

    @Schema(description = "网络接入模式（DIRECT / SSL / SSH_TUNNEL）", example = "DIRECT")
    private String networkMode = "DIRECT";

    private String sshHost;
    private Integer sshPort;
    private String sshUsername;
    private String sshPassword;
    private String sshPrivateKey;
    private String remoteDbHost;
    private Integer remoteDbPort;

    private String sslTrustStorePath;
    private String sslTrustStorePassword;

    private Integer maxPoolSize = 10;
    private Integer minIdle = 1;
    private Long connectionTimeoutMs = 3000L;
    private Integer socketTimeoutMs = 15000;
    private Integer status = 0;
    private String remark;

}
