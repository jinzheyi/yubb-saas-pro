package com.shengyu.module.system.dal.dataobject.plug;

import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 订单项 DO
 *
 * @author 圣钰科技
 */
@TableName("plug_order_item")
@KeySequence("plug_order_item_seq") // 用于 Oracle、PostgreSQL、Kingbase、DB2、H2 数据库的主键自增。如果是 MySQL 等数据库，可不写。
@Data
@EqualsAndHashCode(callSuper = true)
public class PlugOrderItemDO extends TenantBaseDO {

    /**
     * 订单项id
     */
    @TableId
    private Long id;

    /**
     * 插件应用id
     */
    private Long plugAppId;

    /**
     * 订阅时长（0半年 1一年 2长期）
     *
     * 枚举 {@link com.shengyu.module.system.enums.plug.PlugSubscribeDurationEnum}
     */
    private Integer durationType;

    /**
     * 订阅天数（长期为 NULL）
     */
    private Integer durationDays;

    /**
     * 下单时价格快照（单位：分）
     */
    private Long price;

    /**
     * 订单编号
     */
    private String orderNo;

}
