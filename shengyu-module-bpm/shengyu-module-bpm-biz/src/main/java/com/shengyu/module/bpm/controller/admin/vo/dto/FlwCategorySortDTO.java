package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class FlwCategorySortDTO {

    @Schema(description = "流程分类ID")
    private Long categoryId;

    @Schema(description = "流程ID列表")
    private List<Long> processIds;

    public BpmProcessCategory toBpmProcessCategory(Integer sort) {
        BpmProcessCategory fpc = new BpmProcessCategory();
        fpc.setId(categoryId);
        fpc.setSort(sort);
        return fpc;
    }
}
