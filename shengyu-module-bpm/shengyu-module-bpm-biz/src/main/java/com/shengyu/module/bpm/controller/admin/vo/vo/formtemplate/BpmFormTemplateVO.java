package com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.common.base.entity.vo.BpmBaseVO;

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
public class BpmFormTemplateVO extends BpmBaseVO {

	/**
	 * 表单分类ID
	 */
	@Schema(description = "表单分类ID")
	private Long formCategoryId;

	/**
	 * 名称
	 */
	@Schema(description = "名称")
	private String name;

	/**
	 * 唯一编号
	 */
	@Schema(description = "唯一编号")
	private String code;

	/**
	 * 类型 0，设计表单 1，系统表单
	 */
	@Schema(description = "类型 0，设计表单 1，系统表单")
	private Integer type;

	/**
	 * PC端地址
	 */
	@Schema(description = "PC端地址")
	private String pcUrl;

	/**
	 * APP端地址
	 */
	@Schema(description = "APP端地址")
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
	private String remark;

	/**
	 * 状态 0、禁用 1、正常 3，绑定
	 */
	@Schema(description = "状态 0、禁用 1、正常 3，绑定")
	private Integer status;

	/**
	 * 排序
	 */
	@Schema(description = "排序")
	private Integer sort;

	/**
	 * 被流程引用次数（主表单 + 节点附加子表单）
	 */
	@Schema(description = "被流程引用次数")
	private Integer refCount;

	/**
	 * 当前版本引用次数（不含历史版本）
	 */
	@Schema(description = "当前版本引用次数")
	private Integer activeRefCount;

	/**
	 * 历史版本引用次数
	 */
	@Schema(description = "历史版本引用次数")
	private Integer historyRefCount;

	/**
	 * 是否官方预置基线数据（只读保护）
	 */
	@Schema(description = "是否官方预置基线数据（只读保护）")
	private Boolean isPreset;

}
