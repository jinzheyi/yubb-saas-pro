package com.shengyu.module.system.api.plug.dto.order;

import lombok.Data;

@Data
public class PlugOrderItemRespDTO {

    /**
     * 订单项id
     */
    private Long id;

    /**
     * 应用图片
     */
    private String appPic;

    /**
     * 应用名称
     */
    private String appName;

    /**
     * 应用条码
     */
    private String appSn;
    /**
     * 订阅时长（0半年 1一年 2长期）
     */
    private Integer durationType;
    /**
     * 订阅天数（长期为空）
     */
    private Integer durationDays;
    /**
     * 下单时价格快照（单位：分）
     */
    private Long price;

}
