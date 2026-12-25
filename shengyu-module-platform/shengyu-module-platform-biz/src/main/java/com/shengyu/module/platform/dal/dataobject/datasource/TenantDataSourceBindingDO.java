package com.shengyu.module.platform.dal.dataobject.datasource;

import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import lombok.*;

/**
 * 租户与数据源路由绑定 DO（控制面表，永走 master 主库）
 *
 * @author 圣钰科技
 */
@TableName("platform_tenant_ds_binding")
@Data
@EqualsAndHashCode(callSuper = true)
@ToString(callSuper = true)
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TenantDataSourceBindingDO extends BaseDO {

    @TableId
    private Long id;

    /**
     * 租户编号
     */
    private Long tenantId;

    /**
     * 隔离模式（SHARED_POOL / CELL_POOL / DEDICATED_DB / REMOTE_DEDICATED）
     */
    private String isolationMode;

    /**
     * 主数据源 key
     */
    private String primaryDsKey;

    /**
     * 只读从库集群数据源 key 列表（逗号分隔，支持多从库负载均衡）
     */
    private String readonlyDsKeys;

    /**
     * 是否开启租户主从读写分离
     */
    private Boolean rwSplitEnabled;

    /**
     * 只读从库负载均衡策略（ROUND_ROBIN / RANDOM / LEAST_LATENCY）
     */
    private String loadBalanceStrategy;

    /**
     * 写后读粘滞窗口（毫秒）
     */
    private Long masterStickyMs;

    /**
     * 是否跳过 SQL tenant_id 拼接（默认 false，独立库也保留校验）
     */
    private Boolean skipTenantLine;

    /**
     * 是否只读保护态（在线迁库切流窗口）
     */
    private Boolean readOnly;

    private String remark;

}
