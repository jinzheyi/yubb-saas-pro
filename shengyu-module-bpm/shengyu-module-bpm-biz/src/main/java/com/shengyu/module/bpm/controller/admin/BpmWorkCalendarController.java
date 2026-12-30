package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.service.IBpmWorkCalendarService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.time.LocalDate;
import java.util.List;

/**
 * BPM 工作日历配置（法定节假日 / 调休补班）
 */
@Tag(name = "BPM 工作日历")
@RestController
@RequestMapping("/bpm/work-calendar")
public class BpmWorkCalendarController {

    @Resource
    private IBpmWorkCalendarService bpmWorkCalendarService;

    @Operation(summary = "查询指定年份的工作日历配置")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update')")
    @GetMapping("/list")
    public CommonResult<List<BpmWorkCalendar>> list(@RequestParam(value = "year", required = false) Integer year) {
        int targetYear = year != null ? year : LocalDate.now().getYear();
        return CommonResult.success(bpmWorkCalendarService.listByYear(targetYear));
    }

    @Operation(summary = "查询指定年份的工作日历配置（供发起表单日期联动只读查询）")
    @GetMapping("/public-list")
    public CommonResult<List<BpmWorkCalendar>> publicList(@RequestParam(value = "year", required = false) Integer year) {
        int targetYear = year != null ? year : LocalDate.now().getYear();
        return CommonResult.success(bpmWorkCalendarService.listByYear(targetYear));
    }

    @Operation(summary = "新增或覆盖保存日历配置")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/save")
    public CommonResult<Long> save(@Validated @RequestBody BpmWorkCalendarSaveDTO dto) {
        return CommonResult.success(bpmWorkCalendarService.save(dto));
    }

    @Operation(summary = "手动批量维护日历配置（多选日期或日期区间，同日期覆盖）")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/save-batch")
    public CommonResult<Integer> saveBatch(@Validated @RequestBody com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarBatchSaveDTO dto) {
        return CommonResult.success(bpmWorkCalendarService.saveBatch(dto));
    }

    @Operation(summary = "删除日历配置")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @DeleteMapping("/delete/{id}")
    public CommonResult<Boolean> delete(@PathVariable("id") Long id) {
        bpmWorkCalendarService.delete(id);
        return CommonResult.success(true);
    }
}
