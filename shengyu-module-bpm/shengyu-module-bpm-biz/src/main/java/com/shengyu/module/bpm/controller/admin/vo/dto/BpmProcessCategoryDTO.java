package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.groups.Default;


import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程分类
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Getter
@Setter
public class BpmProcessCategoryDTO {

	/**
	 * ID
	 */
	@Schema(description = "ID")
	@NotNull(message = "ID不能为空", groups = {UpdateGroup.class})
	private Long id;

	/**
	 * 名称
	 */
	@Schema(description = "名称")
	@NotNull(message = "名称不能为空", groups = {Default.class, Default.class})
	@Size(max = 50, message = "名称长度不能超过100个字符", groups = {Default.class, Default.class})
	private String name;

	/**
	 * 备注
	 */
	@Schema(description = "备注")
	@Size(max = 255, message = "备注长度不能超过255个字符", groups = {Default.class, Default.class})
	private String remark;

	/**
	 * 父级分类ID
	 */
	@Schema(description = "父级分类ID")
	private Long parentId;

	/**
	 * 排序
	 */
	@Schema(description = "排序")
	@NotNull(message = "排序不能为空", groups = {Default.class, Default.class})
	@PositiveOrZero
	private Integer sort;

    /**
     * 分组管理员用户ID列表（逗号分隔）
     */
    private String adminIds;

}
