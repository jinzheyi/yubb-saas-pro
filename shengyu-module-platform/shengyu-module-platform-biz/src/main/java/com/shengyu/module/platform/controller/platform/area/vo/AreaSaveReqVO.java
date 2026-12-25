package com.shengyu.module.platform.controller.platform.area.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

@Schema(description = "管理后台 - 地区新增/修改 Request VO")
@Data
public class AreaSaveReqVO {

    @Schema(description = "编号（修改时必传）", example = "110000")
    private Integer id;

    @Schema(description = "父地区编号（新增时必传）", example = "110000")
    private Integer parentId;

    @Schema(description = "地区名称", requiredMode = Schema.RequiredMode.REQUIRED, example = "海淀区")
    @NotBlank(message = "地区名称不能为空")
    @Size(max = 64, message = "地区名称长度不能超过 64 个字符")
    private String name;

}
