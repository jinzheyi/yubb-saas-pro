package com.shengyu.module.bpm.controller.admin.vo.vo.formcategory;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.common.base.entity.vo.FlowBaseVO;

import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmFormCategoryVO extends FlowBaseVO {

    /**
     * 父ID
     */
    @Schema(description = "父ID")
    private Long pid;

    /**
     * 名称
     */
    @Schema(description = "名称")
    private String name;

    /**
     * 备注
     */
    @Schema(description = "备注")
    private String remark;

    /**
     * 状态 0、禁用 1、正常
     */
    @Schema(description = "状态 0、禁用 1、正常")
    private Short status;

    /**
     * 排序
     */
    @Schema(description = "排序")
    private Short sort;

}
