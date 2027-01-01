package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 动态数据源注册 DO
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_datasource")
public class BpmDataSourceDO extends BpmBaseDO {

    /**
     * 数据源唯一编码（如 hr_leave_balance）
     */
    private String dsCode;

    /**
     * 数据源名称
     */
    private String dsName;

    /**
     * 数据源类型：SPRING_BEAN / HTTP_API / SQL_QUERY / DICT
     */
    private String dsType;

    /**
     * 连接与执行配置 JSON
     */
    private String configJson;

    /**
     * 入参定义 JSON
     */
    private String paramSchema;

    /**
     * 出参结构定义 JSON
     */
    private String resultSchema;

    /**
     * 状态：0-启用，1-停用
     */
    private Integer status;

    /**
     * 备注说明
     */
    private String remark;

    /**
     * 是否官方预置基线数据（只读保护）
     */
    private Boolean isPreset;
}
