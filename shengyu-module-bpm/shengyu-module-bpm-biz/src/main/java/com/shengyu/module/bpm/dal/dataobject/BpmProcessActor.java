package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程定义参与者
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_process_actor")
public class BpmProcessActor extends BpmBaseDO {

	/**
	 * 流程定义ID
	 */
	private Long processId;

	/**
	 * 参与者ID
	 */
	private Long actorId;

	/**
	 * 参与者
	 */
	private String actorName;

	/**
	 * 参与者类型 0，角色 1，部门
	 */
	private Integer actorType;

}
