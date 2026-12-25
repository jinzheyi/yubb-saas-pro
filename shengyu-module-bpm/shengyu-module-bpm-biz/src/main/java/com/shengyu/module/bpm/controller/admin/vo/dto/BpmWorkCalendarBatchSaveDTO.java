package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;
import java.util.List;

/**
 * 工作日历手动批量维护 DTO（手动多选/日期区间，非文件导入）
 */
@Schema(description = "管理后台 - 工作日历手动批量保存 Request DTO")
@Data
public class BpmWorkCalendarBatchSaveDTO {

    @Schema(description = "手动多选的日期集合 yyyy-MM-dd（优先于日期区间）")
    private List<LocalDate> dates;

    @Schema(description = "日期区间开始（当 dates 为空时使用）")
    private LocalDate startDate;

    @Schema(description = "日期区间结束（当 dates 为空时使用）")
    private LocalDate endDate;

    @Schema(description = "日期类型：0-工作日 1-法定节假日 2-调休补班", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "日期类型不能为空")
    private Integer dayType;

    @Schema(description = "名称", example = "国庆节")
    private String name;

    @Schema(description = "备注")
    private String remark;
}
