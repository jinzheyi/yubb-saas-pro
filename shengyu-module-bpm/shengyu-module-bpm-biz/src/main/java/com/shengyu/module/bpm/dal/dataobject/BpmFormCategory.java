package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.SqlCondition;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程表单分类
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Data
@TableName("sy_bpm_form_category")
@EqualsAndHashCode(callSuper = true)
public class BpmFormCategory extends BpmBaseDO {

	/**
	 * 父ID
	 */
	private Long pid;

	/**
	 * 名称
	 */
	@TableField(condition = SqlCondition.LIKE)
	private String name;

	/**
	 * 备注
	 */
	private String remark;

	/**
	 * 状态 0、禁用 1、正常
	 */
	private Short status;

	/**
	 * 排序
	 */
	private Short sort;

}
