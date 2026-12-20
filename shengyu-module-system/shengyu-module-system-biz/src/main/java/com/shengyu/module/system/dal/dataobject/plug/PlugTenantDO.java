package com.shengyu.module.system.dal.dataobject.plug;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * 租户应用 DO
 *
 * @author 圣钰科技
 */
@TableName("plug_tenant")
@KeySequence("plug_tenant_seq") // 用于 Oracle、PostgreSQL、Kingbase、DB2、H2 数据库的主键自增。如果是 MySQL 等数据库，可不写。
@Data
@EqualsAndHashCode(callSuper = true)
public class PlugTenantDO extends TenantBaseDO {

    /**
     * id
     */
    @TableId
    private Long id;
    /**
     * 插件应用id
     */
    private Long plugAppId;

    /**
     * 状态（0上架 1下架），租户内部自己的操作
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer status;

    /**
     * 状态（0启用 1停用）平台端操作，停用后租户不能使用该插件
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer enable;

    /**
     * 授权来源（0 订购 1 平台赠送 2 试用）
     */
    private Integer source;

    /**
     * 来源订单号（订购时回填，便于追溯）
     */
    private String orderNo;

    /**
     * 授权到期时间（NULL = 永久有效）
     *
     * 到期后菜单合成与接口校验自动失效，由 PlugExpireJob 定时停用兜底
     */
    private LocalDateTime expireTime;

    /**
     * 订阅状态（0有效 1即将到期 2已到期 3已挂起）
     *
     * 授权生命周期状态机，与 status（租户自上下架）、enable（平台停用）各司其职
     *
     * 枚举 {@link com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum}
     */
    private Integer subStatus;

}
