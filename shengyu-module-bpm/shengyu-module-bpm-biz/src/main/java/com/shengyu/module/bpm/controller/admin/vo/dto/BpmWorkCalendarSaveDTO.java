package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

@Schema(description = "管理后台 - 工作日历保存 Request DTO")
@Data
public class BpmWorkCalendarSaveDTO {

    @Schema(description = "日历日期 yyyy-MM-dd", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "日期不能为空")
    private LocalDate calendarDate;

    @Schema(description = "日期类型：0-工作日 1-法定节假日 2-调休补班", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotNull(message = "日期类型不能为空")
    private Integer dayType;

    @Schema(description = "名称", example = "国庆节")
    private String name;

    @Schema(description = "备注")
    private String remark;
}
