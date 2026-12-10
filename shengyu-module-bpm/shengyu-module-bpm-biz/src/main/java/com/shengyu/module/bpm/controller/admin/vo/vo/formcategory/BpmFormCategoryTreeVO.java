package com.shengyu.module.bpm.controller.admin.vo.vo.formcategory;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmFormCategoryTreeVO extends BpmFormCategoryVO {

    /**
     * 父级分类名称
     */
    @Schema(description = "父级分类名称")
    private String parentName;
    /**
     * 子分类列表
     */
    @Schema(description = "子分类列表")
    private List<BpmFormCategoryTreeVO> children;

}
