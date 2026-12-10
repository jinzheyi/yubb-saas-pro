package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.common.core.FormStructure;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

/**
 * 流程定义表单
 *
 * @author 圣钰科技
 * @since 2024-02-29
 */
@Data
public class BpmProcessFormVO {

	@Schema(description = "流程定义表单ID")
	private Long id;

	/**
	 * 流程实例ID
	 */
	@Schema(description = "流程实例ID")
	private Long instanceId;

	/**
	 * 表单内容 {@link FormStructure}
	 */
	@Schema(description = "表单内容")
	private String content;

}

