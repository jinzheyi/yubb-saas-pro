package com.shengyu.module.bpm.api.model.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.io.Serializable;

@Data
@Schema(description = "流程表单模板信息")
public class ApiFormTemplateVO implements Serializable {

    private static final long serialVersionUID = 1L;

    @Schema(description = "主键ID")
    private Long id;

    @Schema(description = "表单分类ID")
    private Long formCategoryId;

    @Schema(description = "名称")
    private String name;

    @Schema(description = "唯一编号")
    private String code;

    @Schema(description = "类型 0：设计表单 1：系统表单")
    private Integer type;

    @Schema(description = "PC端地址")
    private String pcUrl;

    @Schema(description = "APP端地址")
    private String appUrl;

    @Schema(description = "表单JSON内容")
    private String content;

    @Schema(description = "状态 0：禁用 1：正常")
    private Integer status;
}
