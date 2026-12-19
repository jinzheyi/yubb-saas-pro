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

	/**
	 * 分组管理员用户ID列表（逗号分隔；为空表示不限制，设置后仅管理员与超级管理员可维护该分组下的流程）
	 */
	private String adminIds;

}
