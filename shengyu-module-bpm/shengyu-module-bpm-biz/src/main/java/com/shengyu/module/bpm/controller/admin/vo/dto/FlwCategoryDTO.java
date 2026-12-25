package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.groups.Default;


import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class FlwCategoryDTO {

    /**
     * ID
     */
    @Schema(description = "ID")
    @NotNull(message = "ID不能为空", groups = {UpdateGroup.class})
    private Long id;

    /**
     * 父ID
     */
    @Schema(description = "父ID")
    @NotNull(message = "父ID不能为空", groups = {Default.class, Default.class})
    @PositiveOrZero(groups = {Default.class, Default.class})
    private Long pid;

    /**
     * 名称
     */
    @Schema(description = "名称")
    @NotBlank(message = "表单名称不能为空", groups = {Default.class, Default.class})
    @Size(max = 50, message = "表单名称长度不能超过50个字符", groups = {Default.class, Default.class})
    private String name;

    /**
     * 备注
     */
    @Schema(description = "备注")
    @Size(max = 255, message = "备注长度不能超过255个字符", groups = {Default.class, Default.class})
    private String remark;

    /**
     * 状态 0、禁用 1、正常
     */
    @Schema(description = "状态 0、禁用 1、正常")
    @NotNull(message = "状态不能为空", groups = {Default.class, Default.class})
    @PositiveOrZero(groups = {Default.class, Default.class})
    private Short status;

    /**
     * 排序
     */
    @Schema(description = "排序")
    @NotNull(message = "排序不能为空", groups = {Default.class, Default.class})
    @PositiveOrZero(groups = {Default.class, Default.class})
    private Short sort;

}
