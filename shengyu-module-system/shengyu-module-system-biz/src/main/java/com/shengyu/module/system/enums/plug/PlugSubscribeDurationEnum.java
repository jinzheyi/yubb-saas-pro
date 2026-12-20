package com.shengyu.module.system.enums.plug;

import cn.hutool.core.util.ArrayUtil;
import lombok.AllArgsConstructor;
import lombok.Getter;

/**
 * 插件订阅时长枚举
 *
 * 定价档位与 platform_plug_app.price_half_year / price_year / price_permanent 对应，
 * 下单时将价格快照到 plug_order_item.price。
 *
 * @author 圣钰科技
 */
@Getter
@AllArgsConstructor
public enum PlugSubscribeDurationEnum {

    /**
     * 半年
     */
    HALF_YEAR(0, "半年", 180),
    /**
     * 一年
     */
    YEAR(1, "一年", 365),
    /**
     * 长期（永久有效）
     */
    PERMANENT(2, "长期", null),
    ;

    private final Integer type;
    private final String name;
    /**
     * 订阅天数；长期为 null（expire_time 写 NULL = 永久有效）
     */
    private final Integer days;

    public static PlugSubscribeDurationEnum of(Integer type) {
        return ArrayUtil.firstMatch(e -> e.getType().equals(type), values());
    }

}
