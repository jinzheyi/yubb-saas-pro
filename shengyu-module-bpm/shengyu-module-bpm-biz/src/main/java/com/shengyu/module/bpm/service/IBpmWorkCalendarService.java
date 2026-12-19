package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;

import java.util.List;

/**
 * BPM 工作日历配置服务（业务扩展维护接口）
 */
public interface IBpmWorkCalendarService {

    /**
     * 查询指定年份的工作日历配置
     */
    List<BpmWorkCalendar> listByYear(int year);

    /**
     * 新增或按日期覆盖保存一条日历配置
     */
    Long save(BpmWorkCalendarSaveDTO dto);

    /**
     * 手动批量维护日历配置（多选日期或日期区间，同日期覆盖）
     *
     * @return 保存条数
     */
    int saveBatch(com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarBatchSaveDTO dto);

    /**
     * 删除日历配置
     */
    void delete(Long id);
}
