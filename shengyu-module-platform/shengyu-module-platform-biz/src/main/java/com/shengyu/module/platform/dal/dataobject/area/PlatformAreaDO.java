package com.shengyu.module.platform.dal.dataobject.area;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 地区 DO（平台统一维护）
 *
 * 表为全局表（platform 前缀已在租户忽略列表）。id 沿用行政区划编码，
 * 与 shengyu-core 静态数据（area.csv）保持同一 id 空间，IP 定位等引用不受影响；
 * 平台端维护新增的节点使用 90000000+ 号段。
 *
 * @author 圣钰科技
 */
@TableName("platform_area")
@Data
@EqualsAndHashCode(callSuper = true)
public class PlatformAreaDO extends BaseDO {

    /**
     * 地区编号（行政区划编码；维护新增节点使用 90000000+ 号段）
     */
    @TableId(type = IdType.INPUT)
    private Integer id;
    /**
     * 父地区编号
     */
    private Integer parentId;
    /**
     * 地区名称
     */
    private String name;
    /**
     * 地区类型：1 国家 2 省份 3 城市 4 地区（区县） 5 街道
     */
    private Integer type;

}
