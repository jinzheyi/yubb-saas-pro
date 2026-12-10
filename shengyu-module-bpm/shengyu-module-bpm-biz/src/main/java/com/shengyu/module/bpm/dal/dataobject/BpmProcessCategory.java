package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程分类
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_process_category")
public class BpmProcessCategory extends BpmBaseDO {

	/**
	 * 名称
	 */
	private String name;

	/**
	 * 备注
	 */
	private String remark;

	/**
	 * 父级分类ID
	 */
	private Long parentId;

	/**
	 * 排序
	 */
	private Integer sort;

}
