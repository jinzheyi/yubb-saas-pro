package com.shengyu.module.platform.api.plug.dto;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * @Description 插件对象
 * @Author zhusy
 * @Date 2023/4/13 11:02
 * @Version 1.0
 **/
@Data
public class PlugAppRespDTO {

    private Long id;

    /**
     * 条码
     */
    private String appSn;

    /**
     * 应用名称
     */
    private String name;

    /**
     * 状态（0上架 1下架）
     */
    private Integer status;

    /**
     * 状态（0启用 1停用）平台端操作，停用后租户不能使用该插件
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer enable;

    /**
     * 应用主图地址
     */
    private String mainPic;

    /**
     * 概要描述
     */
    private String outline;

    /**
     * 描述
     */
    private String description;

    /**
     * 版本号
     */
    private String version;

    /**
     * 分类
     */
    private String category;

    /**
     * 详情（富文本）
     */
    private String detail;

    /**
     * 半年订阅价（单位：分，NULL = 不提供该时长）
     */
    private Long priceHalfYear;

    /**
     * 一年订阅价（单位：分，NULL = 不提供该时长）
     */
    private Long priceYear;

    /**
     * 长期订阅价（单位：分，NULL = 不提供该时长）
     */
    private Long pricePermanent;

    /**
     * 创建时间
     */
    private LocalDateTime createTime;

}
