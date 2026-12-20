package com.shengyu.module.platform.controller.platform.plug.vo.order;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

@Data
public class PlugOrderItemRespVO {

    /**
     * 订单项id
     */
    @Schema(description = "订单项id", requiredMode = Schema.RequiredMode.REQUIRED, example = "857")
    private Long id;

    /**
     * 应用图片
     */
    @Schema(description = "应用图片")
    private String appPic;

    /**
     * 应用名称
     */
    @Schema(description = "应用名称")
    private String appName;

    /**
     * 应用条码
     */
    @Schema(description = "应用条码")
    private String appSn;
    /**
     * 订阅时长（0半年 1一年 2长期）
     */
    @Schema(description = "订阅时长（0半年 1一年 2长期）", example = "1")
    private Integer durationType;
    /**
     * 订阅天数（长期为空）
     */
    @Schema(description = "订阅天数（长期为空）", example = "365")
    private Integer durationDays;
    /**
     * 下单时价格快照（单位：分）
     */
    @Schema(description = "下单时价格快照（单位：分）", example = "49900")
    private Long price;

}
