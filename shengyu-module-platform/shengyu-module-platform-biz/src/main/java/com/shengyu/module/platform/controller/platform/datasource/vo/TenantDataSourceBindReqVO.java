package com.shengyu.module.platform.controller.platform.datasource.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Schema(description = "平台端 - 租户绑定数据源与隔离策略 Request VO")
@Data
public class TenantDataSourceBindReqVO {

    @Schema(description = "租户编号", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "租户编号不能为空")
    private Long tenantId;

    @Schema(description = "隔离模式（SHARED_POOL / CELL_POOL / DEDICATED_DB / REMOTE_DEDICATED）", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "隔离模式不能为空")
    private String isolationMode;

    @Schema(description = "主数据源 key（SHARED_POOL 时可填 master）", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "主数据源 key 不能为空")
    private String primaryDsKey;

    @Schema(description = "只读从库集群数据源 key 列表（逗号分隔，如 tenant_vip_s1,tenant_vip_s2）")
    private String readonlyDsKeys;

    @Schema(description = "是否开启租户主从读写分离")
    private Boolean rwSplitEnabled = false;

    @Schema(description = "只读从库负载均衡策略（ROUND_ROBIN / RANDOM / LEAST_LATENCY）")
    private String loadBalanceStrategy = "ROUND_ROBIN";

    @Schema(description = "写后读粘滞窗口（毫秒）")
    private Long masterStickyMs = 3000L;

    @Schema(description = "是否跳过 SQL tenant_id 拼接（默认 false，独立库也建议保留校验）")
    private Boolean skipTenantLine = false;

    @Schema(description = "是否开启只读保护态（在线迁库切流窗口）")
    private Boolean readOnly = false;

    @Schema(description = "防误降级确认标记：从独立/分组库直接切回共享池时必须显式传 true")
    private Boolean forceDowngrade = false;

    private String remark;

}
