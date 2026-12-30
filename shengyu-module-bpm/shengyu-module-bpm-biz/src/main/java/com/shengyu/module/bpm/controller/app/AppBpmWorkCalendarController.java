package com.shengyu.module.bpm.controller.app;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.BpmWorkCalendarController;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * App 端工作日历只读查询 Controller（自动挂载于 /app-api/bpm/work-calendar/**）
 */
@Tag(name = "App 端 BPM 工作日历")
@RestController
@RequestMapping("/bpm/work-calendar")
@Validated
public class AppBpmWorkCalendarController {

    @Resource
    private BpmWorkCalendarController delegate;

    @Operation(summary = "查询指定年份的工作日历配置（供发起表单日期联动只读查询）")
    @GetMapping("/public-list")
    public CommonResult<List<BpmWorkCalendar>> publicList(@RequestParam(value = "year", required = false) Integer year) {
        return delegate.publicList(year);
    }
}
