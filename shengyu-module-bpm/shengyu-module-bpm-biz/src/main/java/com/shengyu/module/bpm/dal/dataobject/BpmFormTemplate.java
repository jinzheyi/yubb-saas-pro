package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.SqlCondition;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程表单模板
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_form_template")
public class BpmFormTemplate extends BpmBaseDO {

	/**
	 * 表单分类ID
	 */
	private Long formCategoryId;

	/**
	 * 名称
	 */
	@TableField(condition = SqlCondition.LIKE)
	private String name;

	/**
	 * 唯一编号
	 */
	private String code;

	/**
	 * 类型 0，设计表单 1，系统表单
	 */
	private Integer type;

	/**
	 * PC端地址
	 */
	private String pcUrl;

	/**
	 * APP端地址
	 */
	private String appUrl;

	/**
	 * 内容
	 */
	private String content;

	/**
	 * 备注
	 */
	private String remark;

	/**
	 * 状态 0、禁用 1、正常 3，绑定
	 */
	private Integer status;

	/**
	 * 排序
	 */
	private Integer sort;

	/**
	 * 是否官方预置基线数据（只读保护）
	 */
	private Boolean isPreset;

}
