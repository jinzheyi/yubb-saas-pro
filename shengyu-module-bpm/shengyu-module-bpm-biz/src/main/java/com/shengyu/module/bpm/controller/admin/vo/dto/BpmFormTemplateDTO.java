package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.groups.Default;


import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程表单模板
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Getter
@Setter
public class BpmFormTemplateDTO {

	/**
	 * ID
	 */
	@Schema(description = "ID")
	@NotNull(message = "ID不能为空", groups = {UpdateGroup.class})
	private Long id;

	/**
	 * 表单分类ID
	 */
	@Schema(description = "表单分类ID")
	@NotNull(message = "表单分类ID不能为空", groups = {Default.class, Default.class})
	@PositiveOrZero(groups = {Default.class, Default.class})
	private Long formCategoryId;

	/**
	 * 名称
	 */
	@Schema(description = "名称")
	@NotNull(message = "名称不能为空", groups = {Default.class, Default.class})
	@Size(max = 100, message = "名称长度不能超过100个字符", groups = {Default.class, Default.class})
	private String name;

	/**
	 * 类型 0，设计表单 1，系统表单
	 */
	@Schema(description = "类型 0，设计表单 1，系统表单")
	@PositiveOrZero(groups = {Default.class, Default.class})
	private Integer type;

	/**
	 * PC端地址
	 */
	@Schema(description = "PC端地址")
	@Size(max = 255, message = "PC端地址长度不能超过255个字符", groups = {Default.class, Default.class})
	private String pcUrl;

	/**
	 * APP端地址
	 */
	@Schema(description = "APP端地址")
	@Size(max = 255, message = "APP端地址长度不能超过255个字符", groups = {Default.class, Default.class})
	private String appUrl;

	/**
	 * 内容
	 */
	@Schema(description = "内容")
	private String content;

	/**
	 * 备注
	 */
	@Schema(description = "备注")
	@Size(max = 255, message = "备注长度不能超过255个字符", groups = {Default.class, Default.class})
	private String remark;

	/**
	 * 状态 0、禁用 1、正常 3，绑定
	 */
	@Schema(description = "状态 0、禁用 1、正常 3，绑定")
	@NotNull(message = "状态不能为空", groups = {Default.class, Default.class})
	@PositiveOrZero(groups = {Default.class, Default.class})
	private Integer status;

	/**
	 * 排序
	 */
	@Schema(description = "排序")
	@NotNull(message = "排序不能为空", groups = {Default.class, Default.class})
	@PositiveOrZero(groups = {Default.class, Default.class})
	private Integer sort;

}
