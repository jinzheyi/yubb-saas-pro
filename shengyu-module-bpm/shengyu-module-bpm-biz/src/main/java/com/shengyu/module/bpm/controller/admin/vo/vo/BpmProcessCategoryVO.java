package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;

import java.util.List;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程定义分类VO
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Getter
@Setter
public class BpmProcessCategoryVO {

    @Schema(description = "流程分类ID")
    private Long categoryId;

    @Schema(description = "流程分类名称")
    private String categoryName;

    @Schema(description = "备注")
    private String categoryRemark;

    @Schema(description = "父级分类ID")
    private Long categoryParentId;

    @Schema(description = "排序")
    private Integer categorySort;

    @Schema(description = "流程定义信息列表")
    private List<BpmProcessVO> processList;

    @Schema(description = "子集数据")
    private List<BpmProcessCategoryVO> children;

    public static BpmProcessCategoryVO of(BpmProcessCategory fpc) {
        BpmProcessCategoryVO vo = new BpmProcessCategoryVO();
        vo.setCategoryId(fpc.getId());
        vo.setCategoryName(fpc.getName());
        vo.setCategoryRemark(fpc.getRemark());
        vo.setCategoryParentId(fpc.getParentId());
        vo.setCategorySort(fpc.getSort());
        return vo;
    }
}
