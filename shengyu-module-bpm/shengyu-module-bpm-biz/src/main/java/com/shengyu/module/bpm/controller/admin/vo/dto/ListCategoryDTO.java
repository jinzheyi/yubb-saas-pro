package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Getter;
import lombok.Setter;

/**
 * @author 圣钰科技
 * @data: 2025-09-04  14:38
 * @Description:
 * @Version: 圣钰科技
 */
@Getter
@Setter
public class ListCategoryDTO {

  @Schema(description = "关键词")
  private String keyword;

  @Schema(description = "流程分类id")
  private Long processCategoryId;

  @Schema(description = "是否需要查询流程表单信息,默认不查")
  private Boolean processFromSearch = Boolean.FALSE;

}
