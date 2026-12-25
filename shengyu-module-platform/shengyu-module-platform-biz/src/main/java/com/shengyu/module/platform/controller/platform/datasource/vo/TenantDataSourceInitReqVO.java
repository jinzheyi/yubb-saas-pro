package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Schema(description = "平台端 - 租户独立库纯净表结构初始化与存量数据同步 Request VO")
@Data
public class TenantDataSourceInitReqVO {

    @Schema(description = "目标数据源编号", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "数据源编号不能为空")
    private Long dsId;

    @Schema(description = "目标租户编号", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "租户编号不能为空")
    private Long tenantId;

    @Schema(description = "是否同步该租户在共享库中的存量业务数据（true=老租户升级独立库，false=全新租户仅建纯净空表）")
    private Boolean syncTenantData = true;

}
