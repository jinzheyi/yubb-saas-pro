package com.shengyu.module.system.controller.admin.plug.vo.orderitem;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotNull;

/**
* 订单项 Base VO，提供给添加、修改、详细的子 VO 使用
* 如果子 VO 存在差异的字段，请不要添加到这里，影响 Swagger 文档生成
*/
@Data
public class PlugOrderItemBaseVO {

    @Schema(description = "插件应用id")
    private Long plugAppId;

    @Schema(description = "订阅时长（0半年 1一年 2长期）", example = "1")
    private Integer durationType;

    @Schema(description = "订阅天数（长期为空）", example = "365")
    private Integer durationDays;

    @Schema(description = "下单时价格快照（单位：分）", example = "49900")
    private Long price;

    @Schema(description = "订单编号", required = true)
    @NotNull(message = "订单编号不能为空")
    private String orderNo;

}
