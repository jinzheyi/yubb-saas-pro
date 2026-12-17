package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import com.shengyu.framework.bpm.common.constant.BizFlowConstant;
import java.util.Date;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程转办配置
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_transfer_configure")
public class BpmTransferConfigure extends BpmBaseDO {

	/**
	 * 用户ID
	 */
	private String userId;

	/**
	 * 转办开始时间
	 */
	@JsonFormat(timezone = "GMT+8", pattern = BizFlowConstant.DATE_MM_SS)
	private Date beginTime;

	/**
	 * 转办结束时间
	 */
	@JsonFormat(timezone = "GMT+8", pattern = BizFlowConstant.DATE_MM_SS)
	private Date endTime;

	/**
	 * 转办人ID
	 */
	private String transferId;

	/**
	 * 是否启用（1=启用 0=禁用）
	 */
	private Integer enable;

	/**
	 * 生效流程范围（processKey 列表 JSON，为空表示全部流程）
	 */
	private String processScope;

	/**
	 * 是否同步转交当前名下在途待办（1=是 0=否）
	 */
	private Integer transferExisting;

}
