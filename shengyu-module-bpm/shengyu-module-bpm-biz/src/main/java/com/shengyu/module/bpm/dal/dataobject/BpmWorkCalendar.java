package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDate;

/**
 * BPM 工作日历（业务扩展：法定节假日 / 调休补班日）
 *
 * <p>dayType：0-工作日 1-法定节假日 2-调休补班（强制工作日）</p>
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_work_calendar")
public class BpmWorkCalendar extends BpmBaseDO {

    /**
     * 日历日期
     */
    private LocalDate calendarDate;

    /**
     * 日期类型：0-工作日 1-法定节假日 2-调休补班
     */
    private Integer dayType;

    /**
     * 名称（如：国庆节、春节调休补班）
     */
    private String name;

    /**
     * 备注
     */
    private String remark;

    /**
     * 是否官方预置基线数据（只读保护）
     */
    private Boolean isPreset;
}
